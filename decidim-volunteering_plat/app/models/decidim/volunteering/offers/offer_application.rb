# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferApplication < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_applications"

        include Decidim::FilterableResource
        include Decidim::Volunteering::Ransackable
        include Decidim::Loggable

        module ApplicationStatusType
          ACCEPTED = "accepted"
          AWAITING = "awaiting"
          SUBMITTED = "submitted"
          IN_RECRUITMENT = "in_recruitment"
          REJECTED = "rejected"
          RESIGNATION = "resignation"
        end

        # Documents stay deterministic so a profile lookup and the copied value share one ciphertext.
        # The remaining personal columns are not filtered in SQL.
        encrypts :pesel, deterministic: true
        encrypts :passport_number, deterministic: true
        encrypts :residence_card_number, deterministic: true
        encrypts :first_name, :last_name, :contact_first_name, :contact_last_name
        encrypts :birth_date, :phone_number, :email
        encrypts :street_name, :building_no, :apartment_no, :postal_code, :city
        encrypts :contact_phone_no, :contact_email

        # Rails `normalizes` would wrap the encrypted type and hide plaintext from extended queries.
        before_validation :normalize_encrypted_personal_data
        after_save :refresh_name_blind_index, if: :refresh_name_blind_index?

        before_save :check_tag

        belongs_to :offer,
                   class_name: "Decidim::Volunteering::Offer",
                   foreign_key: "decidim_volunteering_offer_id"
        belongs_to :user,
                   class_name: "Decidim::User",
                   foreign_key: "decidim_user_id",
                   optional: true

        has_many :languages,
                 class_name: "Decidim::Volunteering::Offers::OfferApplicationLanguage",
                 foreign_key: "decidim_volunteering_offer_application_id",
                 dependent: :destroy

        has_many :offer_application_positions,
                 class_name: "Decidim::Volunteering::Offers::OfferApplicationPosition",
                 foreign_key: "decidim_volunteering_offer_application_id",
                 dependent: :destroy

        has_many :offer_application_tags,
                 dependent: :destroy,
                 class_name: "Decidim::Volunteering::Offers::OfferApplicationTag",
                 foreign_key: "decidim_volunteering_offer_application_id"

        has_many :positions,
                 through: :offer_application_positions,
                 source: :position
        has_many :offer_tags,
                 through: :offer_application_tags,
                 source: :offer_tag

        has_many :offer_event_block_registrations,
                 class_name: "Decidim::Volunteering::Offers::OfferEventBlockRegistration",
                 foreign_key: "decidim_volunteering_offer_application_id",
                 dependent: :destroy

        # dependent: :destroy prevents FK violations when applications are cascade-destroyed.
        # OfferApplicationNote has a FK to applications without ON DELETE CASCADE.
        has_many :notes,
                 class_name: "Decidim::Volunteering::Offers::OfferApplicationNote",
                 foreign_key: "decidim_volunteering_offer_application_id",
                 dependent: :destroy

        has_many :name_blind_indexes,
                 class_name: "Decidim::Volunteering::Offers::NameBlindIndex",
                 foreign_key: "decidim_volunteering_offer_application_id",
                 dependent: :delete_all

        enum :status, { new: "new", read: "read" }, suffix: true, default: "new"
        enum :application_status, { awaiting: "awaiting", in_recruitment: "in_recruitment", accepted: "accepted", rejected: "rejected", resignation: "resignation", submitted: "submitted" }, suffix: true

        before_save :track_status_change
        before_save :set_accepted_at
        after_commit :send_status_change_notification, if: :should_send_status_notification?

        scope :individual_application, -> { where(application_type: "individual") }
        scope :group_application, -> { where(application_type: %w(family_groups scholar_groups employees_groups)) }
        scope :completed, -> { where(application_status: %w(accepted in_recruitment awaiting)).where(offer: { status: :archived }) }

        scope :sort_by_title, lambda { |dir = :asc|
          locale = Decidim::ALLOWED_LOCALES.include?(I18n.locale.to_s) ? I18n.locale.to_s : "pl"
          safe_dir = Decidim::ALLOWED_SORT_DIRECTIONS.include?(dir.to_s.upcase) ? dir.to_s.upcase : "ASC"
          joins(:offer).order(Arel.sql("offer.title->>'#{locale}' #{safe_dir}"))
        }
        scope :sort_by_publish_date, ->(dir = :asc) { order(:created_at => dir) }

        scope :sort_by_offer_positions, ->(dir = :asc) { order(offer_positions: dir) }

        IDENTITY_DOCUMENT_ATTRIBUTES = %i[pesel passport_number residence_card_number].freeze
        PERSONAL_TEXT_ATTRIBUTES = %i[
          first_name last_name contact_first_name contact_last_name
          birth_date phone_number email
          street_name building_no apartment_no postal_code city
          contact_phone_no contact_email
        ].freeze
        ENCRYPTED_PERSONAL_ATTRIBUTES = (IDENTITY_DOCUMENT_ATTRIBUTES + PERSONAL_TEXT_ATTRIBUTES).freeze

        def self.ransackable_attributes(auth_object = nil)
          super.grep_v(/\A(?:#{ENCRYPTED_PERSONAL_ATTRIBUTES.join("|")})\z/)
        end

        def self.log_presenter_class_for(_log)
          Decidim::Volunteering::Offers::AdminLog::OfferApplicationPresenter
        end

        def completed?
          %w(accepted in_recruitment awaiting).member?(application_status.to_s) && offer.status_archived?
        end

        def family_application?
          %w(family_groups).member?(application_type)
        end

        def group_application?
          %w(family_groups scholar_groups employees_groups).member?(application_type)
        end

        def individual_application?
          application_type == "individual"
        end

        def applied_positions
          return [] if application_data.blank?

          application_data["positions"] || []
        end

        def full_name
          if individual_application?
            "#{first_name} #{last_name}".strip
          elsif group_application?
            "#{contact_first_name} #{contact_last_name}".strip
          else
            user&.name || ""
          end
        end

        private

        def track_status_change
          return unless application_status_changed?

          self.status_history ||= []
          self.status_history << {
            status: application_status,
            changed_at: Time.current
          }
        end

        def set_accepted_at
          return unless application_status_changed?
          
          # Set accepted_at when status changes to accepted (only first time)
          if application_status == "accepted" && accepted_at.nil?
            self.accepted_at = Time.current
          end
        end

        def check_tag
          return unless application_status_changed?
          return if offer_tags.empty?
          return unless %w(rejected resignation).include?(application_status)

          offer_application_tags.destroy_all
        end

        def normalize_encrypted_personal_data
          self.class::IDENTITY_DOCUMENT_ATTRIBUTES.each do |attribute|
            assign_encrypted_value(attribute, Decidim::Volunteering::Accounts::UserAdditionalData.normalize_identity_document(attribute, public_send(attribute)))
          end

          self.class::PERSONAL_TEXT_ATTRIBUTES.each do |attribute|
            assign_encrypted_value(attribute, Decidim::Volunteering::Accounts::UserAdditionalData.normalize_address_value(public_send(attribute)))
          end
        end

        def assign_encrypted_value(attribute, normalized)
          return if normalized == public_send(attribute)

          public_send("#{attribute}=", normalized)
        end

        def refresh_name_blind_index?
          previously_new_record? || saved_change_to_first_name? || saved_change_to_last_name?
        end

        def refresh_name_blind_index
          NameBlindIndex.rebuild_for(self)
        end

        def should_send_status_notification?
          return false unless user.present?
          return false unless saved_change_to_application_status?
          
          # Send notification only for specific status changes
          %w(accepted rejected in_recruitment).include?(application_status)
        end

        def send_status_change_notification
          Decidim::Volunteering::Offers::Admin::VerificationOfferMailer
            .send_application_status_changed_to_volunteer(self)
            .deliver_later
        end
      end
    end
  end
end
