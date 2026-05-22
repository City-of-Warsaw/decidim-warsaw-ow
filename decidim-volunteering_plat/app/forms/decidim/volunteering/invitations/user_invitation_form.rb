# frozen_string_literal: true

module Decidim
  module Volunteering
    module Invitations
      class UserInvitationForm < Decidim::Form

        include Decidim::HasUploadValidations
        include Decidim::VolunteeringPlat::UserHelper
        include Decidim::Volunteering::UserValidationHelper

        attribute :invitation_token, String
        attribute :first_name, String
        attribute :last_name, String
        attribute :email, String
        attribute :password, String
        attribute :password_confirm, String
        attribute :tos_agreement, Boolean
        attribute :presidential_agreement, Boolean
        attribute :partner_organization_name, String
        
        validates :first_name, presence: true
        validates :last_name, presence: true
        validates :email, presence: true
        validates :password, presence: true
        validates :password_confirm, presence: true
        validates :invitation_token, presence: true
        validates :tos_agreement, acceptance: true
        validates :presidential_agreement, acceptance: true
        validates :partner_organization_name, presence: true
        validate :passwords_match

        private

        def passwords_match
          return if password == password_confirm

          errors.add(:password, :password_not_match)
          errors.add(:password_confirm, I18n.t("errors.attributes.password.password_not_match"))
        end
      end
    end
  end
end
