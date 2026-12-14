# frozen_string_literal: true

module Decidim
  module Volunteering
    class Event < ApplicationRecord
      self.table_name = "decidim_volunteering_events"

      include Decidim::HasAttachments
      include Decidim::Forms::HasQuestionnaire
      include Decidim::HasUploadValidations
      include Decidim::FilterableResource
      include Decidim::Volunteering::Ransackable
      include Decidim::Searchable
      include Decidim::TranslatableResource
      include Decidim::VolunteeringPlat::DataFormattingHelper
      include Decidim::Volunteering::Events::EventsFilteringHelper

      after_validation :geocode, if: -> { address.present? && address_changed? }
      before_validation :set_city, if: -> { in_person? }

      attribute :volunteer_age, :integer

      EVENT_CITY = "Warszawa"

      QUESTIONS_LIMIT = 20

      EVENT_STATUS_ACTIVE = "active"
      EVENT_STATUS_ARCHIVED = "archived"
      EVENT_STATUS_CANCELLED = "cancelled"

      CATEGORIES = { training: :training, study_visit: :study_visit, conference: :conference, workshop: :workshop, special_event: :special_event }.freeze
      SPONSORSHIP = { city_partial_sponsorship: :city_partial_sponsorship, city_full_sponsorship: :city_full_sponsorship }.freeze

      MAX_ADDITIONAL_CATEGORIES = 2
      MAX_DURATION_IN_DAYS = 3
      MAX_SPONSORSHIPS = 4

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

      scope :active, -> { where(event_status: EVENT_STATUS_ACTIVE) }

      scope :archived, -> { where(event_status: EVENT_STATUS_ARCHIVED) }

      belongs_to :organization,
                 foreign_key: "decidim_organization_id",
                 class_name: "Decidim::Organization"
      belongs_to :user,
                 foreign_key: "decidim_user_id",
                 class_name: "Decidim::User"

      has_many :extra_sponsorships,
               foreign_key: "decidim_volunteering_event_id",
               class_name: "Decidim::Volunteering::EventSponsorship",
               dependent: :destroy

      has_many :applications, class_name: "Decidim::Volunteering::Events::EventApplication", foreign_key: "decidim_volunteering_event_id", dependent: :destroy
      has_many :applicants, through: :applications, source: :user

      has_one_attached :event_image
      validates_upload :event_image, uploader: Decidim::ImageUploader

      scope :sort_by_publish_date, ->(dir = :asc) { order(:created_at => dir) }

      attribute :volunteer_age, :integer
      enum :volunteer_age, { lt_13: 0, bt_13_15: 13, bt_16_17: 16, gt_18: 18 }, prefix: true
      enum :registration_method, { decidim_form: "decidim_form", email: "email", external: "external" }, prefix: true
      enum :location_type, { exact_address: "exact_address", districts: "districts" }, prefix: true
      enum :event_status, { active: EVENT_STATUS_ACTIVE, archived: EVENT_STATUS_ARCHIVED, canceled: EVENT_STATUS_CANCELLED }, prefix: true

      delegate :count, to: :applications, prefix: true

      def address
        [street_name, building_no, city, postal_code].join(",")
      end

      def address_changed?
        street_name_changed? || building_no_changed? || postal_code_changed? || city_changed?
      end

      def event_format
        online? ? FORMAT_TYPES[:online] : FORMAT_TYPES[:in_person]
      end

      def incoming_event?
        event_start_date > Time.zone.now && event_status_active?
      end

      def in_progress?
        return false if event_start_date.nil? && event_end_date.nil?

        event_start_date <= Time.zone.now && event_end_date >= Time.zone.now
      end

      def archived?
        return true unless event_status_active?

        registration_end_date < Time.zone.now
      end

      def visible?
        registration_start_date <= Time.zone.now && registration_end_date >= Time.zone.now
      end

      def formatted_postal_code
        format_zip_code(postal_code)
      end

      def applied_by?(user)
        return false if user.nil?

        applicants.exists?(user.id)
      end

      def one_day_event?
        event_end_date.to_date == event_start_date.to_date
      end

      def has_coordinate?
        latitude.present? && longitude.present?
      end

      def full_street_name
        format_street_name(street_name, building_no, apartment_no)
      end

      def self.log_presenter_class_for(_log)
        Decidim::Volunteering::Events::AdminLog::EventPresenter
      end

      def presenter
        Decidim::Volunteering::Events::EventPresenter.new(self)
      end

      def volunteer_event?
        recipients.member?(Decidim::VolunteeringPlat.role("volunteer"))
      end

      def organizer_event?
        recipients.member?(Decidim::VolunteeringPlat.role("organizer"))
      end

      def set_city
        self.city = EVENT_CITY
      end

      # Requirement 4.4.5: the portal search finds events by the organizer name too.
      def organizer_name
        user&.additional_data&.partner_organization&.name
      end

      searchable_fields({
                          organization_id: :decidim_organization_id,
                          A: :title,
                          B: :organizer_name,
                          D: :description,
                          datetime: :created_at,
                          index_on_create: -> { true },
                          index_on_update: ->(event) { event.event_status_active? }
                        })

      [:title, :description].each { |column| ransacker_i18n(column) }

      ransack_alias :search_text, :title_or_description
    end
  end
end
