# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        class EventForm < Decidim::Form

          include ApplicationHelper

          include TranslatableAttributes
          include AttachmentAttributes
          include Decidim::HasUploadValidations
          include Decidim::VolunteeringPlat::DataFormattingHelper

          translatable_attribute :title, String
          translatable_attribute :description, String

          RECIPIENTS = %w(volunteer organizer).freeze

          attribute :age, String
          attribute :event_start_date, Decidim::Attributes::TimeWithZone
          attribute :event_end_date, Decidim::Attributes::TimeWithZone
          attribute :recipients, [String]
          attribute :registration_method, String
          attribute :registration_email, String
          attribute :registration_url, String
          attribute :registration_start_date, Decidim::Attributes::TimeWithZone
          attribute :registration_end_date, Decidim::Attributes::TimeWithZone
          attribute :main_category, String
          attribute :categories, [String]
          attribute :format_type, [String]
          attribute :location_type, String
          attribute :street_name, String
          attribute :building_no, String
          attribute :apartment_no, String
          attribute :postal_code, String
          attribute :city, String, default: Event::EVENT_CITY
          attribute :district, String
          attribute :place_name, String
          attribute :districts, [String]
          attribute :attachment, ::Decidim::AttachmentForm
          attribute :sponsorships, [String]
          attribute :extra_sponsorships, [EventSponsorshipForm]
          attribute :latitude, String
          attribute :longitude, String
          attribute :leading_person, String
          attribute :event_status, String

          attachments_attribute :documents
          attachments_attribute :photos
          include Decidim::Volunteering::GalleryFileExtensions

          attribute :event_image

          attribute :remove_event_image, Boolean, default: false

          validates :title, :description, translatable_presence: true
          validates :main_category, presence: true

          validates :event_image, passthru: { to: Decidim::Volunteering::Event }
          validates :registration_method, inclusion: { in: Decidim::Volunteering::Event.registration_methods }
          validates :event_start_date, :event_end_date, :registration_start_date, :registration_end_date, presence: true
          validates :categories, length: { maximum: Event::MAX_ADDITIONAL_CATEGORIES }

          validate :recipient_selection
          validate :validate_event_location_format
          validate :validate_event_location_type
          validate :validate_event_address

          validate :validate_visibility_dates
          validate :validate_registration_dates
          validate :validate_sponsorship
          validate :validate_age
          validate :validate_districts

          def add_attachments
            Array(add_documents).compact_blank
          end

          def attachments
            Array(documents)
          end

          def map_model(model)
            super
            self.postal_code = format_zip_code(model.postal_code)
            case model.registration_method
            when "email"
              self.registration_email = model.registration_extra_data
            when "external"
              self.registration_url = model.registration_extra_data
            end
            self.attachment = if model.documents.first.present?
                                { file: model.documents.first.file, title: translated_attribute(model.documents.first.title) }
                              else
                                {}
                              end
            self.format_type << "online" if model.online?
            self.format_type << "in_person" if model.in_person?
          end

          def categories=(value)
            super(value.compact_blank)
          end

          def category_list
            Decidim::Volunteering::Event::CATEGORIES.keys.map do |category|
              [I18n.t("categories.#{category}", scope: "decidim.volunteering.events"), category]
            end
          end

          def format_type_options
            Decidim::Volunteering::Event::FORMAT_TYPES.keys.map do |type|
              [type, I18n.t("#{type}", scope: "activemodel.attributes.event")]
            end
          end

          def location_type_select
            Decidim::Volunteering::Event.location_types.map do |type|
              [
                I18n.t("type_of_location.#{type.first}", scope: "decidim.volunteering.offers"),
                type.first
              ]
            end
          end

          def internal_registration?
            registration_method == "decidim_form"
          end

          def recipients_list
            RECIPIENTS.map do |recipient|
              [Decidim::VolunteeringPlat.role(recipient), I18n.t("event_form_recipients.#{recipient}", scope: "decidim.volunteering.events")]
            end
          end

          def category_checked?(category)
            categories.member?(category.to_s)
          end

          def category_disabled?(category, main_category)
            category.to_s == main_category.to_s || (categories.exclude?(category.to_s) && categories.compact_blank.length >= Event::MAX_ADDITIONAL_CATEGORIES)
          end

          def districts_select
            options = [["all", I18n.t("districts.warsaw.all", scope: "decidim.volunteering.offers")]]
            options.concat(Decidim::VolunteeringPlat::Districts.districts)
          end

          def sponsorship_checked?(sponsorship)
            return true if sponsorships.empty? && sponsorship.empty?

            sponsorships.member?(sponsorship.to_s)
          end

          def districts_checked?(district)
            districts.member?(district.to_s)
          end

          def recipient_checked?(recipient)
            recipients.member?(recipient.to_s)
          end

          def extra_sponsorships_to_persist
            extra_sponsorships.reject(&:deleted)
          end

          def format_type_selected?(value)
            format_type.member?(value.to_s)
          end

          def in_person?
            format_type_selected?("in_person")
          end

          def online?
            format_type_selected?("online")
          end

          def exact_address_selected?
            location_type == "exact_address"
          end

          def districts_selected?
            location_type == "districts"
          end

          def training_category_selected?
            main_category == "training" || categories.member?("training")
          end

          def volunteer_recipient_selected?
            recipients.member?(Decidim::VolunteeringPlat.role("volunteer"))
          end

          def organizer_recipient_selected?
            recipients.member?(Decidim::VolunteeringPlat.role("organizer"))
          end

          def age_selection_hidden?
            !volunteer_recipient_selected?
          end

          private

          def recipient_selection
            return if recipients.reject(&:blank?).any?

            errors.add(:recipients, I18n.t("decidim.volunteering.events.admin.event.form.errors.recipient_not_selected"))
          end

          def validate_visibility_dates
            return if registration_start_date.blank? || registration_end_date.blank? || event_start_date.blank? || event_end_date.blank?

            event_duration_in_days = (event_end_date.to_date - event_start_date.to_date).to_i + 1
            if event_duration_in_days > Event::MAX_DURATION_IN_DAYS
              errors.add(:event_start_date, I18n.t("decidim.volunteering.events.admin.event.event_dates_day_difference_too_big", days: Event::MAX_DURATION_IN_DAYS))
              errors.add(:event_end_date, I18n.t("decidim.volunteering.events.admin.event.event_dates_day_difference_too_big", days: Event::MAX_DURATION_IN_DAYS))
            end

            if event_start_date > event_end_date
              errors.add(:event_start_date, I18n.t("decidim.volunteering.events.admin.event.event_start_date_greater_than_event_end_date"))
              errors.add(:event_end_date, I18n.t("decidim.volunteering.events.admin.event.event_end_date_lower_than_event_start_date"))
            end

            errors.add(:event_start_date, :date_in_past) if event_start_date.to_date.past? && (!persisted? || (event.present? && event_start_date != event.event_start_date))
            errors.add(:event_end_date, :date_in_past) if event_end_date.to_date.past? && (!persisted? || (event.present? && event_end_date != event.event_end_date))
          end

          def validate_registration_dates
            return if registration_start_date.blank? || registration_end_date.blank? || event_start_date.blank? || event_end_date.blank?

            if registration_start_date > registration_end_date
              errors.add(:registration_start_date, I18n.t("decidim.volunteering.events.admin.event.registration_start_date_greater_than_registration_end_date"))
              errors.add(:registration_end_date, I18n.t("decidim.volunteering.events.admin.event.registration_end_date_lower_than_registration_start_date"))
              return
            end

            errors.add(:registration_start_date, I18n.t("decidim.volunteering.events.admin.event.registration_start_date_greater_than_event_start_date")) if registration_start_date.to_date > event_start_date.to_date
            errors.add(:registration_start_date, :date_in_past) if registration_start_date.to_date.past? && (!persisted? || (event.present? && registration_start_date != event.registration_start_date))

            errors.add(:registration_end_date, I18n.t("decidim.volunteering.events.admin.event.registration_end_date_greater_than_event_end_date")) if registration_end_date.to_date > event_end_date.to_date
            errors.add(:registration_end_date, :date_in_past) if registration_end_date.to_date.past? && (!persisted? || (event.present? && registration_end_date != event.registration_end_date))
          end

          def validate_event_location_format
            return if format_type.compact_blank.present?

            errors.add(:format_type, I18n.t("decidim.volunteering.events.admin.errors.event_location_not_selected"))
          end

          def validate_event_address
            return unless in_person? && exact_address_selected?

            errors.add(:street_name, :required) if street_name.blank?
            errors.add(:building_no, :required) if building_no.blank?
            errors.add(:postal_code, :required) if postal_code.blank?
            errors.add(:district, :required) if district.blank?
            errors.add(:city, :required) if city.blank?

            PostalCodeValidator.new(attributes: [:postal_code]).validate_each(self, :postal_code, postal_code)
          end

          def validate_event_location_type
            return unless in_person?

            errors.add(:location_type, :invalid) if location_type.blank?
          end

          def validate_sponsorship
            total_size = sponsorships.compact_blank.length + extra_sponsorships.length
            return if total_size <= Event::MAX_SPONSORSHIPS

            errors.add(:sponsorships, I18n.t("decidim.volunteering.events.admin.event.max_sponsorships", max_sponsorships: Event::MAX_SPONSORSHIPS))
          end

          def validate_age
            return unless recipients.member?(Decidim::VolunteeringPlat.role("volunteer"))

            errors.add(:age, :not_selected) unless age.present?
          end

          def validate_districts
            return unless in_person? && districts_selected?

            errors.add(:districts, :required) if districts.compact_blank.empty?
          end

          def event
            context[:event]
          end
        end
      end
    end
  end
end
