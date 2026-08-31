# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      class InstitutionForm < Decidim::Form
        include Decidim::HasUploadValidations
        include Decidim::TranslatableAttributes

        translatable_attribute :description, String

        # FAQ fields - translatable attributes
        translatable_attribute :faq_about_us, String
        translatable_attribute :faq_mission_values, String
        translatable_attribute :faq_volunteers_role, String
        translatable_attribute :faq_what_makes_us_unique, String
        translatable_attribute :faq_volunteers_support, String
        translatable_attribute :contact_additional_info, String
        attribute :name, String
        attribute :short_name, String
        attribute :email, String
        attribute :phone_number, String
        attribute :website, String
        attribute :street_name, String
        attribute :building_no, String
        attribute :apartment_no, String
        attribute :postal_code, String
        attribute :city, String
        attribute :logo, Decidim::Attributes::Blob
        attribute :nip, String
        attribute :krs, String
        attribute :regon, String
        attribute :is_branch, Boolean
        attribute :legal_form, String
        attribute :video, String
        attribute :social_media, Object
        attribute :contact_email, String
        attribute :contact_phone, String

        validates :name, presence: true
        validates :description, translatable_presence: true
        validates :phone_number, presence: true
        validates :email, presence: true
        validates :building_no, presence: true
        validates :postal_code, presence: true
        validates :city, presence: true
        validates :website, url: true
        attribute :contact_email, presence: true
        attribute :contact_phone, presence: true
        validates :regon, presence: true, regon: true
        validates :krs, krs: true
        validates :nip, format: { with: /\A\d{10,11}\z/, message: :invalid }, allow_blank: true
        validates :contact_email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
        validates :logo, passthru: { to: Decidim::Volunteering::Institutions::Institution }
        validate :logo_presence
        validates :contact_email, presence: true

        attr_accessor :social_media_labels, :social_media_urls

        def social_media_labels
          @social_media_labels ||= []
        end

        def social_media_urls
          @social_media_urls ||= []
        end

        def initialize(attributes = {})
          @social_media_labels = attributes.delete(:social_media_labels) || []
          @social_media_urls = attributes.delete(:social_media_urls) || []
          super(attributes)
        end

        private

        def logo_presence
          # If new logo was uploaded, validation passes
          return if logo.present?

          institution = context[:institution]

          # For new institutions (no context), allow creation without logo (e.g., migration)
          return unless institution

          # Check if institution currently has a logo (either on main or draft)
          draft = institution.has_draft? ? institution.current_draft : nil
          has_existing_logo = institution.logo&.attached? || draft&.logo&.attached?

          # If institution has existing logo but no new logo provided, user is trying to remove it
          # This prevents removing an existing logo without replacing it
          if has_existing_logo
            errors.add(:logo, :blank)
          end
        end
      end
    end
  end
end
