# frozen_string_literal: true

module Decidim
  module Volunteering
    class Offer < ApplicationRecord
      self.table_name = "decidim_volunteering_offers"

      include Decidim::TranslatableResource
      include Decidim::HasAttachments
      include Decidim::Forms::HasQuestionnaire
      include Decidim::VolunteeringPlat::DataFormattingHelper
      include Decidim::Loggable
      include Decidim::FilterableResource
      include Decidim::Volunteering::Ransackable
      include Decidim::Searchable
      include Decidim::TranslatableAttributes

      FILE_UPLOAD_SIZE_LIMIT = 5.megabytes

      RECIPIENTS = { individuals: :individuals, family_groups: :family_groups, scholar_groups: :scholar_groups, employees_groups: :employees_groups }.freeze
      OFFER_TYPES = { once: :once, permanent: :permanent }.freeze
      BENEFITS = {
        agreement: :agreement,
        certificate: :certificate,
        free_public_transport: :free_public_transport,
        insurance: :insurance,
        integration_meetings: :integration_meetings,
        meals: :meals,
        travel_reimbursement: :travel_reimbursement,
        training: :training,
        uniform: :uniform
      }.freeze
      MODULES = { task_teams: :task_teams, calendars: :calendars, work_card: :work_card, document_generator: :document_generator, document_register: :document_register }.freeze
      VOLUNTEER_AGE = { lt_13: 0, bt_13_15: 13, bt_16_17: 16, gt_18: 18 }.freeze
      RECIPIENTS_TYPES = { individuals: :individuals, groups: :groups }.freeze
      POSITIONS_ENABLED_OPTIONS = { true: "true", false: "false" }.freeze

      QUESTIONS_LIMIT = 20
      after_validation :geocode, if: -> { address.present? && address_changed? }

      belongs_to :organization
      belongs_to :parent_offer, class_name: "Decidim::Volunteering::Offer", foreign_key: "decidim_volunteering_offer_parent_id", optional: true
      has_many :drafts, class_name: "Decidim::Volunteering::Offer", foreign_key: "decidim_volunteering_offer_parent_id", dependent: :destroy
      has_many :tasks, class_name: "Decidim::Volunteering::Task", foreign_key: "decidim_volunteering_offer_id", dependent: :destroy
      has_many :positions, class_name: "Decidim::Volunteering::Position", foreign_key: "decidim_volunteering_offer_id", dependent: :destroy
      has_many :additional_requirements, class_name: "Decidim::Volunteering::AdditionalRequirement", foreign_key: "decidim_volunteering_offer_id", dependent: :destroy
      has_many :extra_benefits, class_name: "Decidim::Volunteering::Benefit", foreign_key: "decidim_volunteering_offer_id", dependent: :destroy
      has_many :applications, class_name: "Decidim::Volunteering::Offers::OfferApplication", foreign_key: "decidim_volunteering_offer_id", dependent: :destroy
      has_many :applicants, through: :applications, source: :user
      belongs_to :institution, class_name: "Decidim::Volunteering::Institutions::Institution", foreign_key: "decidim_volunteering_institution_id"
      belongs_to :verifier, class_name: "Decidim::User", foreign_key: "decidim_verifier_id", optional: true
      has_many :organizer_praises, class_name: "Decidim::Volunteering::OrganizerPraise", foreign_key: "decidim_volunteering_offer_id", dependent: :destroy
      has_many :surveys, class_name: "Decidim::Volunteering::Offers::OfferSurvey", foreign_key: "decidim_volunteering_offer_id", dependent: :destroy
      has_many :offer_categories,
               dependent: :destroy,
               class_name: "Decidim::Volunteering::OfferCategory",
               foreign_key: "decidim_volunteering_offer_id"

      has_many :categories,
               through: :offer_categories,
               source: :offer_category

      has_many :offer_tags,
               class_name: "Decidim::Volunteering::Offers::OfferTag",
               foreign_key: "decidim_volunteering_offer_id",
               dependent: :destroy

      has_many :task_teams,
               class_name: "Decidim::Volunteering::Offers::OfferTaskTeam",
               foreign_key: "decidim_volunteering_offer_id",
               dependent: :destroy

      has_many :offer_events, dependent: :destroy, class_name: "Decidim::Volunteering::Offers::OfferEvent", foreign_key: "decidim_volunteering_offer_id"
      has_many :document_templates, class_name: "Decidim::Volunteering::DocumentGenerator::DocumentTemplate", foreign_key: "decidim_volunteering_offer_id", dependent: :destroy
      # dependent: :destroy is required to avoid FK violations when hard-deleting draft/revision offers.
      # OfferFile has a FK constraint to offers without ON DELETE CASCADE.
      has_many :offer_files, class_name: "Decidim::Volunteering::Offers::OfferFile", foreign_key: "decidim_volunteering_offer_id", dependent: :destroy

      translatable_fields :title, :description

      geocoded_by :address do |object, results|
        if results.present?
          object.latitude = results.first.latitude
          object.longitude = results.first.longitude
        else
          object.latitude = nil
          object.longitude = nil
        end
      end

      scope :published_offer, -> { where(status: [:active, :published_changes_required, :published_verifying]) }
      scope :individual_offer, -> { where("recipients && ARRAY[?]::varchar[]", [RECIPIENTS[:individuals]]) }
      scope :group_offer, -> { where("recipients && ARRAY[?]::varchar[]", RECIPIENTS.values.excluding(:individuals)) }
      scope :filter_by_published_in_current_organization, lambda { |organization|
        where(organization_id: organization.id).where(status: [:active, :archived])
      }

      def address
        [address_street, address_number, address_city, address_postal_code].join(",")
      end

      def address_changed?
        address_street_changed? || address_number_changed? || address_postal_code_changed? || address_city_changed?
      end

      def online?
        location_type == "online"
      end

      def districts?
        location_type == "districts"
      end

      def individual_offer?
        recipients.member?(RECIPIENTS[:individuals].to_s)
      end

      def group_offer?
        RECIPIENTS.values.excluding(:individuals).member?(recipients.first&.to_sym)
      end

      def has_benefits?
        volunteer_benefits.any? || extra_benefits.any?
      end

      def calendars_enabled?
        modules.include?("calendars")
      end

      def modules_enabled?
        modules.compact_blank.any?
      end

      def full_street_name
        format_street_name(address_street, address_number, address_premises)
      end

      def applied_by?(user)
        return false if user.nil?

        applicants.exists?(user.id)
      end

      def public?
        status_active? && visibility_start_date >= Time.zone.now && visibility_end_date <= Time.zone.now
      end

      def self.log_presenter_class_for(_log)
        Decidim::Volunteering::Offers::AdminLog::OfferPresenter
      end

      def presenter
        Decidim::Volunteering::Offers::OfferPresenter.new(self)
      end

      searchable_fields({
                          organization_id: :organization_id,
                          A: :title,
                          D: :description,
                          datetime: :created_at,
                          index_on_create: lambda {
                            true
                          },
                          index_on_update: lambda {
                            true
                          }
                        })

      [:title, :description].each { |column| ransacker_i18n(column) }

      ransack_alias :search_text, :title_or_description

      scope :sort_by_title, lambda { |dir = :asc|
        locale = Decidim::ALLOWED_LOCALES.include?(I18n.locale.to_s) ? I18n.locale.to_s : "pl"
        order(Arel.sql("decidim_volunteering_offers.title->>'#{locale}'") => dir)
      }
      scope :sort_by_publish_date, ->(dir = :asc) { order(:created_at => dir) }
      scope :sort_by_visibility_end_date, ->(dir = :asc) { order(:visibility_end_date => dir) }

      # Add ransackers for sorting by translated values
      # These ransackers check for revision offers and use their values if present
      ransacker :registration_method_translated do
        Arel.sql("
          CASE COALESCE(
            (SELECT registration_method 
             FROM decidim_volunteering_offers revision_offers 
             WHERE revision_offers.decidim_volunteering_offer_parent_id = decidim_volunteering_offers.id 
             AND revision_offers.status = 'revision' 
             LIMIT 1),
            decidim_volunteering_offers.registration_method
          )
            WHEN 'email' THEN 1
            WHEN 'external' THEN 2
            WHEN 'decidim_form' THEN 3
          END
        ")
      end

      ransacker :recipients_translated do
        Arel.sql("
          CASE COALESCE(
            (SELECT recipients[1] 
             FROM decidim_volunteering_offers revision_offers 
             WHERE revision_offers.decidim_volunteering_offer_parent_id = decidim_volunteering_offers.id 
             AND revision_offers.status = 'revision' 
             LIMIT 1),
            decidim_volunteering_offers.recipients[1]
          )
            WHEN 'employees_groups' THEN 1
            WHEN 'family_groups' THEN 2
            WHEN 'scholar_groups' THEN 3
            WHEN 'individuals' THEN 4
          END
        ")
      end

      ransacker :status_translated do
        Arel.sql("
          CASE status
            WHEN 'active' THEN 1
            WHEN 'deleted' THEN 2
            WHEN 'draft' THEN 3
            WHEN 'verifying' THEN 4
            WHEN 'published_verifying' THEN 5
            WHEN 'revision' THEN 6
            WHEN 'expired' THEN 7
            WHEN 'changes_required' THEN 8
            WHEN 'published_changes_required' THEN 9
            WHEN 'archived' THEN 10
          END
        ")
      end
      attribute :volunteers_management, :string
      enum :volunteers_management, { yes_key: "yes", no_key: "no" }, prefix: true
      enum :registration_method, { decidim_form: "decidim_form", email: "email", external: "external" }, prefix: true
      enum :location_type, { exact_address: "exact_address", districts: "districts", online: "online", away: "away" }, prefix: true
      enum :engagement_time, { provide_guidelines: "provide_guidelines", determined_individually: "determined_individually" }, prefix: true
      enum :publication_method, { automatically: "automatically", manual: "manual" }, prefix: true

      # Offer statuses:
      ##  :draft - The offer is a draft, visible only to organizers, not yet submitted for verification.
      ##  :changes_required - The offer requires changes before publication.
      ##  :verifying - The offer is awaiting verification by an administrator before publication.
      ##  :revision - Temporary version which is removed when administrator approves a revision offer.
      ##  :published_changes_required - Changes are required after publication (e.g., following feedback).
      ##  :published_verifying - A previously published offer is awaiting re-verification by an administrator.
      ##  :active - The offer is active and visible to users.
      ##  :expired - The offer has expired; the submission period has ended.
      ##  :archived - The offer has been archived and is no longer active.
      ##  :deleted - The offer has been deleted.
      enum :status, { active: "active",
                      archived: "archived",
                      changes_required: "changes_required",
                      deleted: "deleted",
                      draft: "draft",
                      expired: "expired",
                      revision: "revision",
                      verifying: "verifying",
                      published_changes_required: "published_changes_required",
                      published_verifying: "published_verifying" }, prefix: true
    end
  end
end
