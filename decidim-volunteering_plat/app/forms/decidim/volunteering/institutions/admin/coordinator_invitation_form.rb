# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class CoordinatorInvitationForm < Decidim::Form
          attribute :email, String
          attribute :email_consent, Boolean

          validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
          validates :email_consent, acceptance: true

          validate :email_not_already_coordinator
          validate :email_not_already_invited
          validate :email_not_already_used_in_system
          validate :email_not_invited_to_other_institutions

          private

          def email_not_already_coordinator
            return unless email.present? && context.institution

            existing_user = Decidim::User.find_by(email: email, organization: context.institution.organization)
            return unless existing_user

            existing_organizer = context.institution.organizers.joins(:user).find_by(decidim_users: { id: existing_user.id })
            
            if existing_organizer
              errors.add(:email, I18n.t("decidim.admin.institutions.coordinator_invitation.errors.already_coordinator"))
            end
          end

          def email_not_already_invited
            return unless email.present? && context.institution

            existing_invitation = context.institution.invitations.pending.valid.find_by(email: email)
            
            if existing_invitation
              errors.add(:email, I18n.t("decidim.admin.institutions.coordinator_invitation.errors.already_invited"))
            end
          end

          def email_not_already_used_in_system
            return unless email.present? && context.institution

            existing_user = Decidim::User.find_by(email: email, organization: context.institution.organization)
            
            if existing_user
              # Check if user already has any role - if yes, they cannot be invited as organizer
              if existing_user.roles.any?
                role_name = if existing_user.admin?
                             I18n.t("decidim.roles.admin")
                           else
                             user_role = existing_user.roles.first
                             I18n.t("decidim.admin.models.user.fields.roles.#{user_role}")
                           end
                errors.add(:email, I18n.t("decidim.admin.institutions.coordinator_invitation.errors.email_already_used_with_role", 
                                         role: role_name))
              end
            end
          end

          def email_not_invited_to_other_institutions
            return unless email.present? && context.institution

            # Find all active invitations (pending and valid) for this email in other institutions
            other_institutions_invitations = Decidim::Volunteering::Institutions::Invitation
              .joins(:institution)
              .where(email: email)
              .where.not(institution: context.institution)
              .where("decidim_volunteering_institutions.decidim_organization_id = ?", context.institution.organization.id)
              .pending
              .valid
            
            if other_institutions_invitations.exists?
              errors.add(:email, I18n.t("decidim.admin.institutions.coordinator_invitation.errors.already_invited_to_other_institution"))
            end
          end
        end
      end
    end
  end
end
