module Decidim
  module Volunteering
    module Institutions
      class Institution < ApplicationRecord
        self.table_name = "decidim_volunteering_institutions"

        include Decidim::HasUploadValidations
        include Decidim::FilterableResource
        include Decidim::Volunteering::Ransackable
        include Decidim::Loggable
        include Decidim::Searchable
        include Decidim::TranslatableAttributes
        include Decidim::TranslatableResource
        include Decidim::VolunteeringPlat::DataFormattingHelper
        include Decidim::VolunteeringPlat::PaperTrailSnapshot
        include Decidim::VolunteeringPlat::SoftDeletable

        has_paper_trail limit: 1, on: [:update], ignore: [:status, :updated_at, :verification_date, :verification_comment, :verifier_id], meta: {
          additional_data: ->(record) { record.papertrail_associations_snapshot || record.papertrail_associations_snapshot_attributes }
        }

        belongs_to :organization, class_name: "Decidim::Organization", foreign_key: "decidim_organization_id"
        belongs_to :verifier, class_name: "Decidim::User", optional: true
        belongs_to :parent, class_name: "Decidim::Volunteering::Institutions::Institution", optional: true
        has_many :drafts, -> { order(created_at: :desc) }, class_name: "Decidim::Volunteering::Institutions::Institution", foreign_key: "parent_id", dependent: :destroy
        has_many :organizers, class_name: "Decidim::Volunteering::Accounts::UserAdditionalData", foreign_key: "volunteering_institution_id"
        has_many :offers, class_name: "Decidim::Volunteering::Offer", foreign_key: "decidim_volunteering_institution_id"
        has_many :invitations, class_name: "Decidim::Volunteering::Institutions::Invitation", dependent: :destroy

        has_one_attached :logo
        validates_upload :logo, uploader: InstitutionLogoUploader

        # REGON uniqueness validation - allow reusing REGON from rejected institutions
        # Only one non-branch institution can have the same REGON per organization
        # Multiple branches can have the same REGON (even the same as the main institution)
        validates :regon, uniqueness: {
          scope: [:decidim_organization_id],
          conditions: -> { where.not(status: [Enums::InstitutionStatus::REJECTED, Enums::InstitutionStatus::DELETED, Enums::InstitutionStatus::DRAFT]).where(is_branch: false) },
          message: :taken
        }, if: -> { regon.present? && !is_branch? && !skip_regon_validation? && regon_changed? && !draft_of_same_institution? }

        validates :regon, presence: true
        validate :debug_regon_uniqueness

        # Attribute to skip REGON validation in specific contexts (e.g., cyclic verification job)
        attr_accessor :skip_regon_validation

        # Method to check if REGON validation should be skipped
        def skip_regon_validation?
          @skip_regon_validation == true
        end

        # NIP can have length from 8 to 11 digits
        validates :nip, format: { with: /\A\d{10,11}\z/, message: :invalid }, allow_blank: true

        ALLOWED_SORT_DIRECTIONS = %w[asc desc ASC DESC].freeze

        scope :sort_by_publish_date, ->(dir = :asc) { order(:created_at => dir) }
        scope :sort_by_verification_date, lambda { |dir = :asc|
          safe_dir = ALLOWED_SORT_DIRECTIONS.include?(dir.to_s) ? dir.to_s.upcase : "ASC"
          order(Arel.sql("CASE WHEN verification_date IS NULL THEN 0 ELSE 1 END #{safe_dir}, verification_date #{safe_dir}"))
        }
        scope :unverified_first, lambda {
          order(
            Arel.sql("CASE
              WHEN status = '#{Enums::InstitutionStatus::NEW}' THEN 1
              WHEN status = '#{Enums::InstitutionStatus::REQUIRES_VALIDATION}' THEN 2
              WHEN status = '#{Enums::InstitutionStatus::REQUIRES_CYCLIC_VALIDATION}' THEN 3
              WHEN status = '#{Enums::InstitutionStatus::CONFIRMED}' THEN 4
              WHEN status = '#{Enums::InstitutionStatus::REJECTED}' THEN 5
              WHEN status = '#{Enums::InstitutionStatus::DELETED}' THEN 6
              ELSE 7
            END ASC"),
            :created_at => :asc
          )
        }

        enum :status, {
          new: Enums::InstitutionStatus::NEW,
          confirmed: Enums::InstitutionStatus::CONFIRMED,
          rejected: Enums::InstitutionStatus::REJECTED,
          requires_validation: Enums::InstitutionStatus::REQUIRES_VALIDATION,
          requires_cyclic_validation: Enums::InstitutionStatus::REQUIRES_CYCLIC_VALIDATION,
          deleted: Enums::InstitutionStatus::DELETED,
          draft: Enums::InstitutionStatus::DRAFT
        }, prefix: true

        # Scopes for versioning system
        scope :main_institutions, -> { where(parent_id: nil) }
        scope :draft_versions, -> { where.not(parent_id: nil).where(status: Enums::InstitutionStatus::DRAFT) }
        scope :active, -> { where.not(status: [Enums::InstitutionStatus::DELETED, Enums::InstitutionStatus::DRAFT]) }
        
        # Soft delete scopes
        scope :not_deleted, -> { where(deleted_at: nil) }
        scope :deleted, -> { where.not(deleted_at: nil) }

        def active_offers
          offers.status_active
                .where("visibility_start_date <= :current_date AND visibility_end_date >= :current_date", current_date: Time.zone.today)
                .sort_by_visibility_end_date
        end

        def formatted_phone_number
          format_phone_number(phone_number)
        end

        def formatted_contact_phone
          format_phone_number(contact_phone)
        end

        def formatted_postal_code
          format_zip_code(postal_code)
        end

        def full_street
          format_street_name(street_name, building_no, apartment_no)
        end

        def display_name
          short_name.presence || name
        end

        def self.institution_logo_uploader
          InstitutionLogoUploader.new(self, :logo)
        end

        def self.logo_allowed_extensions
          institution_logo_uploader.extension_allowlist
        end

        def self.logo_max_dimensions
          "#{institution_logo_uploader.max_image_height_or_width}x#{institution_logo_uploader.max_image_height_or_width}"
        end

        def self.logo_max_file_size(organization)
          (((Decidim::OrganizationSettings.for(organization).upload_maximum_file_size / 1024 / 1024) * 100) / 100).round
        end

        def status_in?(statuses)
          statuses.member?(status)
        end

        def verified?
          verified_at.present? || [
            Enums::InstitutionStatus::CONFIRMED,
            Enums::InstitutionStatus::REQUIRES_CYCLIC_VALIDATION
          ].include?(status.to_s)
        end

        # Returns the total count of organizer praises for all offers belonging to this institution
        # Uses a single query with join instead of N+1 count queries
        def recommendations
          Decidim::Volunteering::OrganizerPraise
            .joins(:offer)
            .where(decidim_volunteering_offers: { decidim_volunteering_institution_id: id })
            .count
        end

        def self.log_presenter_class_for(_log)
          Decidim::Volunteering::Institutions::AdminLog::InstitutionPresenter
        end

        translatable_fields :description

        searchable_fields({
                            A: :name,
                            B: :short_name,
                            D: :description,
                            datetime: :created_at,
                            index_on_create: lambda {
                              true
                            },
                            index_on_update: lambda {
                              true
                            }
                          })

        [:description].each { |column| ransacker_i18n(column) }
        ransack_alias :search_text, :name_or_short_name_or_description
        ransack_alias :name_or_description, :name_or_short_name_or_description

        # Scope to find institutions with active organizers
        scope :with_active_organizers, lambda {
          joins(organizers: :user).where(decidim_users: { deleted_at: nil })
        }

        # Method to check if the institution has active organizers
        def active_organizers
          organizers.joins(:user).where(decidim_users: { deleted_at: nil })
        end

        # Check if the institution can be deleted.
        # Active invitations are not a blocking condition - they will be destroyed
        # as part of the deletion process in DeleteInstitution.
        def can_be_deleted?
          active_organizers.empty?
        end

        # Versioning methods
        def main_institution?
          parent_id.nil?
        end

        def draft?
          status == Enums::InstitutionStatus::DRAFT
        end

        def main_institution
          main_institution? ? self : parent
        end

        def current_draft
          return self if draft?
          drafts.first
        end

        def has_draft?
          main_institution? && drafts.any?
        end

        def create_draft_version
          return self if draft?

          # Delete existing draft if any
          drafts.destroy_all

          # Create new draft
          draft_attributes = attributes.except("id", "created_at", "updated_at")
          draft_attributes["parent_id"] = id
          draft_attributes["status"] = Enums::InstitutionStatus::DRAFT

          draft = self.class.new(draft_attributes)
          
          # Copy logo if present
          if logo.attached? && logo.blob.present?
            begin
              draft.logo.attach(logo.blob)
            rescue ActiveRecord::InvalidForeignKey => e
              Rails.logger.warn "Failed to copy logo to draft: #{e.message}. Skipping logo copy."
              # Skip logo copy if blob is invalid or missing
            end
          end

          draft.save!
          draft
        end

        def publish_draft!
          return false unless draft?
          return false unless parent.present?

          parent_inst = parent
          
          ActiveRecord::Base.transaction do
            # Copy all attributes except id, timestamps, parent_id
            update_attributes = attributes.except("id", "created_at", "updated_at", "parent_id")
            update_attributes["status"] = parent_inst.status # Preserve original status
            
            parent_inst.update!(update_attributes)
            
            # Copy logo if present
            if logo.attached? && logo.blob.present?
              begin
                parent_inst.logo.purge if parent_inst.logo.attached?
                parent_inst.logo.attach(logo.blob)
              rescue ActiveRecord::InvalidForeignKey => e
                Rails.logger.warn "Failed to copy logo from draft to parent: #{e.message}. Skipping logo copy."
                # Skip logo copy if blob is invalid or missing
              end
            end
            
            # Delete draft safely - handle searchable callbacks properly
            begin
              destroy!
            rescue NoMethodError => e
              # Matched by method and receiver: the message text differs between Ruby versions (3.4 changed it).
              if e.name == :id && e.receiver.nil?
                Rails.logger.warn "Searchable callback failed for draft institution #{id}: #{e.message}. Using delete instead."
                # Fall back to delete without callbacks if searchable fails
                delete
              else
                raise e
              end
            end
          end
          
          true
        end

        def publish_draft_if_exists!
          current_draft&.publish_draft!
        end

        # Check if this draft is for the same institution (parent has same REGON)
        def draft_of_same_institution?
          return false unless draft? && parent.present?
          parent.regon == regon
        end

        private

        def debug_regon_uniqueness
          return unless regon.present? && !is_branch? && !skip_regon_validation?

          existing_institutions = self.class.where(
            regon:,
            decidim_organization_id:,
            is_branch: false
          ).where.not(status: [Enums::InstitutionStatus::REJECTED, Enums::InstitutionStatus::DELETED])

          Rails.logger.error "Found #{existing_institutions.count} existing institutions with same REGON"
          existing_institutions.each do |inst|
            Rails.logger.error "  - Institution ID: #{inst.id}, Status: #{inst.status}, Name: #{inst.name}"
          end

          conflicts = existing_institutions.where.not(id:)
          Rails.logger.error "Found #{conflicts.count} conflicting institutions"
          conflicts.each do |inst|
            Rails.logger.error "  - Conflict ID: #{inst.id}, Status: #{inst.status}, Name: #{inst.name}"
          end
        end

        def papertrail_associations_snapshot_attributes
          {
            logo_attached: logo.attached?,
            logo_filename: logo.attached? ? logo.blob.filename.to_s : nil
          }
        rescue StandardError => e
          Rails.logger.error "Error in papertrail_associations_snapshot_attributes: #{e.message}"
          {}
        end
      end
    end
  end
end
