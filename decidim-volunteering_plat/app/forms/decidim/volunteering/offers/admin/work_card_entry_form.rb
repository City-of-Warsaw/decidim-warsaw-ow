module Decidim
  module Volunteering
    module Offers
      module Admin
        class WorkCardEntryForm < Decidim::Form
          include TranslatableAttributes
          include TranslationsHelper

          translatable_attribute :event_name, String
          attribute :start_date, Decidim::Attributes::TimeWithZone, default: Time.zone.now.change(sec: 0)
          attribute :end_date, Decidim::Attributes::TimeWithZone, default: Time.zone.now.change(sec: 0)
          attribute :hours, Float, default: 0.0
          attribute :addition_method, String, default: "manual"
          attribute :deleted, Boolean, default: false

          validates :event_name, translatable_presence: true
          validates :hours, presence: true
          validates :start_date, :end_date, presence: true, unless: :deleted

          validate :validate_dates, unless: :deleted
          validate :validate_end_date, unless: :deleted

          def validate_dates
            errors.add(:start_date, I18n.t("work_cards.start_date_greater_than_end_date", scope: "decidim.volunteering.admin")) if start_date > end_date
          end

          def validate_end_date
            errors.add(:end_date, I18n.t("work_cards.end_date_in_the_future", scope: "decidim.volunteering.admin")) if end_date.present? && end_date > Time.current
          end

          def to_param
            return id if id.present?

            "work-card-entry-id"
          end
        end
      end
    end
  end
end
