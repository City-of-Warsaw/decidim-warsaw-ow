# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class ResendCoordinatorInvitation < Decidim::Command
          def initialize(institution, invitation, current_user)
            @institution = institution
            @invitation = invitation
            @current_user = current_user
          end

          def call
            return broadcast(:invalid) unless can_resend_invitation?

            transaction do
              extend_invitation_validity!
              send_invitation_email!
            end

            broadcast(:ok)
          end

          private

          attr_reader :institution, :invitation, :current_user

          def can_resend_invitation?
            invitation.expired? && !invitation.accepted?
          end

          def extend_invitation_validity!
            invitation.update!(expires_at: 30.days.from_now)
          end

          def send_invitation_email!
            Decidim::Volunteering::Institutions::Admin::CoordinatorInvitationMailer
              .invitation_email(invitation: invitation, user: current_user)
              .deliver_now
          end
        end
      end
    end
  end
end
