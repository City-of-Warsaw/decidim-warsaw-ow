# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # This class holds a Form to create/update translatable offers from Decidim's admin panel.
        class OfferForm < Decidim::Form
          include TranslatableAttributes
          include TranslationsHelper
          include AttachmentAttributes
          include HasUploadValidations
          include ApplicationHelper
          include Decidim::Volunteering::Offers::VolunteerLimits

          GROUP_MIN_SIZE = 2
          GROUP_MAX_SIZE = 100

          MIN_POSITIONS = 1
          # MAX_POSITIONS_PER_OFFER defined in VolunteerLimits

          MIN_TASKS = 1
          MAX_TASKS = 10

          MAX_CATEGORIES = 5
          # MAX_TAGS and MAX_TASK_TEAMS defined in VolunteerLimits

          # Basic information
          translatable_attribute :title, String
          attribute :registration_method, String

          attribute :registration_extra_data, String
          # attribute :categories, Array[String]
          attribute :recipients, [String]
          attribute :recipients_type, String

          validates :title, :description, translatable_presence: true
          validates :registration_method, :recipients_type, presence: true

          # Offer parameters
          attribute :offer_types, [String]
          attribute :visibility_start_date, Decidim::Attributes::TimeWithZone
          attribute :visibility_end_date, Decidim::Attributes::TimeWithZone
          attribute :engagement_time, String
          translatable_attribute :engagement_time_guidelines, String
          attribute :location_type, String
          attribute :address_street, String
          attribute :address_number, String
          attribute :address_premises, String
          attribute :address_postal_code, String
          attribute :address_city, String
          attribute :address_district, String
          attribute :place_name, String
          attribute :all_districts, String
          attribute :districts, [String]
          attribute :registration_email, String
          attribute :registration_url, String
          attribute :group_min_size, Integer
          attribute :group_max_size, Integer
          attribute :parent_offer
          attribute :decidim_volunteering_institution_id, Integer

          validates :decidim_volunteering_institution_id, presence: true, if: ->(form) { !form.persisted? && form.current_user.admin? }
          validates :registration_email, presence: true, "valid_email_2/email": { message: I18n.t("errors.attributes.email.invalid_email") }, if: ->(form) { form.email_registration? }
          validates :registration_url, presence: true, url: true, if: ->(form) { form.url_registration? }
          validates :visibility_start_date, :visibility_end_date, :location_type, presence: true
          validates :engagement_time, inclusion: { in: Decidim::Volunteering::Offer.engagement_times }
          validates :engagement_time, presence: true
          validates :group_min_size, numericality: { greater_than_or_equal_to: 2 }, if: ->(form) { form.group_offer? }
          validates :group_max_size, numericality: { less_than_or_equal_to: 100 }, if: ->(form) { form.group_offer? }
          validate :max_duration_visibility_dates
          validate :max_delay_visibility_start_date
          validate :validate_recipient_selection
          validate :visibility_dates_range
          validate :visibility_end_date_not_in_past
          validate :valid_group_size
          validate :validate_benefit_selection
          validate :new_files_within_size_limit

          # Requirements
          translatable_attribute :description, String
          attribute :tasks, [TaskForm]
          attribute :positions_enabled, :boolean
          attribute :positions, [PositionForm]
          attribute :volunteer_age, Integer
          attribute :additional_requirements, [AdditionalRequirementForm]

          validates :description, presence: true, length: { maximum: 1000 }
          validates :engagement_time_guidelines, length: { maximum: 200 }
          validates :tasks, :volunteer_age, presence: true
          validate :min_max_tasks
          validate :min_max_positions
          validates :positions_enabled, inclusion: { in: [true, false, "true", "false"], message: I18n.t("positions_enabled", scope: "decidim.volunteering.offers.admin.errors") }, if: :individuals_recipients?

          # Additional information
          attribute :volunteer_benefits, [String]
          attribute :contact_email, String
          attribute :contact_phone_number, String
          attribute :attachment, ::Decidim::AttachmentForm
          attachments_attribute :documents
          attachments_attribute :photos
          include Decidim::Volunteering::GalleryFileExtensions
          attribute :publication_method, String

          # Decidim 0.32 MultipleAttachmentsMethods reads add_attachments and attachments.
          # The offer wizard still submits downloadable files as documents.
          def add_attachments
            Array(add_documents).compact_blank
          end

          def attachments
            Array(documents)
          end

          # WUM-2853: the 5 MB limit was checked only in the upload dialog. Files already attached (resent on edit)
          # are skipped, so offers with larger legacy files can still be edited.
          def new_files_within_size_limit
            { add_documents:, add_photos: }.each do |field, files|
              files = files.values if files.is_a?(Hash)
              next unless Array(files).any? { |file| new_file_too_big?(file) }

              errors.add(field, I18n.t("decidim.forms.upload.labels.file_size_too_large",
                                       megabytes: Decidim::Volunteering::Offer::FILE_UPLOAD_SIZE_LIMIT / 1.megabyte))
            end
          end

          def new_file_too_big?(file)
            signed_id = file.is_a?(Hash) ? (file[:file] || file["file"]) : file
            blob = ActiveStorage::Blob.find_signed(signed_id) if signed_id.is_a?(String)
            blob.present? && blob.attachments.none? && blob.byte_size > Decidim::Volunteering::Offer::FILE_UPLOAD_SIZE_LIMIT
          end
          attribute :extra_benefits, [BenefitForm]
          attribute :modules, [String]
          attribute :modules_radio, String
          attribute :categories, [Integer]
          validates :modules_radio, presence: true, if: :individuals_recipients?

          validates :contact_email, :contact_phone_number,
                    :volunteer_benefits, presence: true

          validates :contact_email, "valid_email_2/email": true
          validates :contact_phone_number, phone: true

          validate :categories_max_selection
          validate :offer_types_cannot_be_blank

          def offer_types_cannot_be_blank
            if offer_types.blank? || offer_types.reject(&:blank?).empty?
              errors.add(:offer_types, I18n.t("decidim.volunteering.offers.admin.errors.offer_types"))
            end
          end

          def map_model(model)
            super
            self.registration_email = model.registration_extra_data if model.registration_method_email?
            self.registration_url = model.registration_extra_data if model.registration_method_external?
            self.recipients_type = set_recipients_type(model)
            self.modules_radio = set_modules_enabled(model)
            self.positions_enabled = model.positions_enabled

            self.tasks = model.tasks.map do |task|
              Decidim::Volunteering::Offers::Admin::TaskForm.from_model(task)
            end
            self.attachment = if model.documents.first.present?
                                { file: model.documents.first.file, title: translated_attribute(model.documents.first.title) }
                              else
                                {}
                              end
          end

          def allowed_min_group_size = GROUP_MIN_SIZE

          def allowed_max_group_size = GROUP_MAX_SIZE

          def decidim_registration?
            registration_method&.to_sym == :decidim_form
          end

          def email_registration?
            registration_method&.to_sym == :email
          end

          def url_registration?
            registration_method&.to_sym == :external
          end

          def format_visibility_end_date
            if visibility_start_date == visibility_end_date
              visibility_end_date.at_end_of_day
            else
              visibility_end_date
            end
          end

          def recipient_checked?(recipient)
            recipients.member?(recipient.to_s)
          end

          def offer_types_checked?(offer_type)
            offer_types.member?(offer_type.to_s)
          end

          def benefit_checked?(benefit)
            volunteer_benefits.member?(benefit.to_s)
          end

          def category_checked?(category)
            categories.member?(category.to_i)
          end

          def districts_checked?(district)
            districts.member?(district.to_s)
          end

          def exact_address_selected?
            location_type == "exact_address"
          end

          def away_address_selected?
            location_type == "away"
          end

          def individuals_recipients?
            recipients_type == "individuals"
          end

          def modules_checked?(active_module)
            modules.member?(active_module.to_s)
          end

          def registration_methods_checked?(registration_method)
            registration_method&.to_sym == :method
          end

          def tasks_to_persist
            tasks.reject(&:deleted)
          end

          def additional_requirements_to_persist
            additional_requirements.reject(&:deleted)
          end

          def positions_to_persist
            positions.reject(&:deleted)
          end

          def extra_benefits_to_persist
            extra_benefits.reject(&:deleted)
          end

          def categories_max_selection
            return errors.add(:categories, I18n.t("decidim.volunteering.offers.admin.errors.categories.min")) if categories.size < 1

            errors.add(:categories, I18n.t("decidim.volunteering.offers.admin.errors.categories.max", max: MAX_CATEGORIES)) if categories.size > MAX_CATEGORIES
          end

          def min_max_tasks
            return unless tasks.count < MIN_TASKS || tasks.count > MAX_TASKS

            errors.add(:tasks, I18n.t("decidim.volunteering.offers.admin.errors.tasks.min_max", min: MIN_TASKS, max: MAX_TASKS))
          end

          def visibility_dates_range
            return if visibility_end_date.blank? || visibility_start_date.blank?

            if visibility_start_date > visibility_end_date
              errors.add(:visibility_start_date, I18n.t("decidim.volunteering.offers.admin.errors.visibility_dates.start_date_after_end_date"))
              errors.add(:visibility_end_date, I18n.t("decidim.volunteering.offers.admin.errors.visibility_dates.end_date_before_start_date"))
            end
          end

          def visibility_end_date_not_in_past
            return if visibility_end_date.blank?

            if visibility_end_date < Time.zone.now
              errors.add(:visibility_end_date, I18n.t("decidim.volunteering.offers.admin.errors.visibility_dates.end_date_in_past"))
            end
          end

          def valid_group_size
            return if group_min_size.blank? || group_max_size.blank?

            if group_min_size > group_max_size
              errors.add(:group_min_size, :greater_than_group_max_size)
              errors.add(:group_max_size, :lower_than_group_min_size)
            end
          end

          def max_duration_visibility_dates
            return if visibility_end_date.blank? || visibility_start_date.blank?
            return unless seconds_to_days(visibility_end_date - visibility_start_date) > 365

            errors.add(:visibility_start_date, I18n.t(".decidim.volunteering.offers.admin.errors.visibility_dates.max_duration"))
            errors.add(:visibility_end_date, I18n.t("decidim.volunteering.offers.admin.errors.visibility_dates.max_duration"))
          end

          def max_delay_visibility_start_date
            return if visibility_start_date.blank?
            return unless seconds_to_days(visibility_start_date - Time.zone.now) > 90

            errors.add(:visibility_start_date, I18n.t("decidim.volunteering.offers.admin.errors.visibility_dates.max_delay"))
          end

          def max_positions_reached?
            positions.length >= VolunteerLimits::MAX_POSITIONS_PER_OFFER
          end

          def max_tasks_reached?
            tasks.length >= MAX_TASKS
          end

          def min_max_positions
            # Only validate positions when positions are enabled
            return unless positions_enabled.to_s == 'true' || positions_enabled == true
            return unless positions_to_persist.count < MIN_POSITIONS || positions_to_persist.count > MAX_POSITIONS_PER_OFFER

            errors.add(:positions, I18n.t("decidim.volunteering.offers.admin.errors.positions.min")) if positions_to_persist.count < MIN_POSITIONS
            errors.add(:positions, I18n.t("decidim.volunteering.offers.admin.errors.positions.max", max: MAX_POSITIONS_PER_OFFER)) if positions_to_persist.count > MAX_POSITIONS_PER_OFFER
          end

          def type_of_recipients_groups
            Decidim::Volunteering::Offer::RECIPIENTS.keys.excluding(:individuals).map do |type|
              [
                type,
                I18n.t("type_of_recipients.#{type}", scope: "decidim.volunteering.offers")
              ]
            end
          end

          def type_of_recipients_types
            Decidim::Volunteering::Offer::RECIPIENTS_TYPES.keys.map do |type|
              [
                I18n.t("recipients_types.#{type.to_s}", scope: "decidim.volunteering.offers"),
                type
              ]
            end
          end

          def type_of_offer_types_select
            Decidim::Volunteering::Offer::OFFER_TYPES.keys.map do |type|
              [
                type,
                I18n.t("type_of_offers.#{type}", scope: "decidim.volunteering.offers")
              ]
            end
          end

          def type_of_location_select
            Decidim::Volunteering::Offer.location_types.map do |type|
              [
                I18n.t("type_of_location.#{type.first}", scope: "decidim.volunteering.offers"),
                type.first
              ]
            end
          end

          def type_of_benefits_select
            Decidim::Volunteering::Offer::BENEFITS.keys.map do |type|
              [
                type,
                I18n.t("type_of_benefits.#{type}", scope: "decidim.volunteering.offers")
              ]
            end.sort_by { |row| ActiveSupport::Inflector.transliterate(row.last).downcase }
          end

          def modules_select
            Decidim::Volunteering::Offer::MODULES.keys.map do |type|
              [
                type,
                I18n.t("type_of_modules.#{type}", scope: "decidim.volunteering.offers")
              ]
            end
          end

          def engagement_time_radio_options
            [
              { value: Decidim::Volunteering::Offer.engagement_times.keys.first, label: I18n.t("decidim.volunteering.offers.engagement_times.provide_guidelines"), checked: engagement_time?(:provide_guidelines) },
              { value: Decidim::Volunteering::Offer.engagement_times.keys.second, label: I18n.t("decidim.volunteering.offers.engagement_times.determined_individually"), checked: engagement_time?(:determined_individually) }
            ]
          end

          def type_of_positions_enabled_radios
            Decidim::Volunteering::Offer::POSITIONS_ENABLED_OPTIONS.keys.map do |type|
              [
                type,
                I18n.t("positions_enabled_options.#{type}", scope: "decidim.volunteering.offers")
              ]
            end
          end

          def categories_select
            categories.map do |category|
              [
                category.id,
                translated_attribute(category.title)
              ]
            end
          end

          def districts_select
            [
              [I18n.t("districts.warsaw.mokotov", scope: "decidim.volunteering.offers"), "mokotov"],
              [I18n.t("districts.warsaw.praga_south", scope: "decidim.volunteering.offers"), "praga_south"],
              [I18n.t("districts.warsaw.ursynow", scope: "decidim.volunteering.offers"), "ursynow"],
              [I18n.t("districts.warsaw.wola", scope: "decidim.volunteering.offers"), "wola"],
              [I18n.t("districts.warsaw.bielany", scope: "decidim.volunteering.offers"), "bielany"],
              [I18n.t("districts.warsaw.targowek", scope: "decidim.volunteering.offers"), "targowek"],
              [I18n.t("districts.warsaw.downtown", scope: "decidim.volunteering.offers"), "downtown"],
              [I18n.t("districts.warsaw.bemowo", scope: "decidim.volunteering.offers"), "bemowo"],
              [I18n.t("districts.warsaw.bialoleka", scope: "decidim.volunteering.offers"), "bialoleka"],
              [I18n.t("districts.warsaw.ochota", scope: "decidim.volunteering.offers"), "ochota"],
              [I18n.t("districts.warsaw.wawer", scope: "decidim.volunteering.offers"), "wawer"],
              [I18n.t("districts.warsaw.praga_north", scope: "decidim.volunteering.offers"), "praga_north"],
              [I18n.t("districts.warsaw.ursus", scope: "decidim.volunteering.offers"), "ursus"],
              [I18n.t("districts.warsaw.zoliborz", scope: "decidim.volunteering.offers"), "zoliborz"],
              [I18n.t("districts.warsaw.wlochy", scope: "decidim.volunteering.offers"), "wlochy"],
              [I18n.t("districts.warsaw.wilanow", scope: "decidim.volunteering.offers"), "wilanow"],
              [I18n.t("districts.warsaw.rembertow", scope: "decidim.volunteering.offers"), "rembertow"],
              [I18n.t("districts.warsaw.wesola", scope: "decidim.volunteering.offers"), "wesola"]
            ].sort_by { |row| ActiveSupport::Inflector.transliterate(row.first).downcase }
          end

          def age_selection_disabled?
            return false if individuals_recipients?

            family_groups_selected? && recipients.size == 1
          end

          def family_groups_selected?
            recipient_checked?(:family_groups)
          end

          def should_set_no_age_limit?
            family_groups_selected?
          end

          def engagement_time?(value)
            engagement_time&.to_sym == value
          end

          def recipients_type?(value)
            recipients_type&.to_sym == value
          end

          def modules_radio?(value)
            modules_radio&.to_s == value
          end

          def set_recipients_type(model)
            return "individuals" if model.individual_offer?
            return "groups" if model.group_offer?
            nil
          end

          def set_modules_enabled(model)
            return 'yes_key' if model.modules_enabled?
            'no_key'
          end

          def group_offer?
            recipients_type == "groups"
          end

          def validate_benefit_selection
            errors.add(:volunteer_benefits, :required) if volunteer_benefits.compact_blank.blank? && extra_benefits.compact_blank.blank?
          end

          def validate_recipient_selection
            return if recipients_type == "individuals" || recipients.compact_blank.any?

            errors.add(:recipients, I18n.t("recipients_type.not_selected", scope: "decidim.volunteering.offers.admin.errors"))
          end
        end
      end
    end
  end
end
