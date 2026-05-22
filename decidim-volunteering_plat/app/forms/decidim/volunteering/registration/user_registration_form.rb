# frozen_string_literal: true

module Decidim
  module Volunteering
    module Registration
      class UserRegistrationForm < Decidim::RegistrationForm

        attribute :first_name, String
        attribute :last_name, String
        attribute :password_confirm, String
        attribute :account_type, String, default: Decidim::VolunteeringPlat.role("volunteer")
        attribute :presidential_agreement, Boolean
        attribute :rodo, Boolean

        validates :first_name,
                  presence: true,
                  format: { with: /\A[\p{L}]+(?:[ '-][\p{L}]+)*\z/ }
        validates :last_name, presence: true
        # presidential_agreement validation is handled in subclasses with proper conditions
        # rodo is optional - users can choose not to receive newsletters

        validate :passwords_match

        def passwords_match
          return if password == password_confirm

          errors.add(:password, :password_not_match)
          errors.add(:password_confirm, I18n.t("errors.attributes.password.password_not_match"))
        end
      end
    end
  end
end
