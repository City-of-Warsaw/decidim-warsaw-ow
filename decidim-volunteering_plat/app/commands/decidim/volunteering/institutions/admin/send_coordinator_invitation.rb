# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class SendCoordinatorInvitation < Decidim::Command
          include WithGivenConsents

          def initialize(form, institution, current_user)
            @form = form
            @institution = institution
            @current_user = current_user
          end

          def call
            return broadcast(:invalid) if form.invalid?

            ActiveRecord::Base.transaction do
              @invitation = create_invitation
              send_invitation_email
              broadcast(:ok, @invitation)
            end
          rescue StandardError => e
            Rails.logger.error "Error sending coordinator invitation: #{e.message}"
            broadcast(:invalid)
          end

          private

          attr_reader :form, :institution, :current_user, :invitation

          def consents
            { email_consent: form.email_consent }
          end

          def create_invitation
            institution.invitations.create!(
              email: form.email,
              invited_by: current_user,
              expires_at: 7.days.from_now,
              given_consents:
            )
          end

          def send_invitation_email
            Decidim::Volunteering::Institutions::Admin::CoordinatorInvitationMailer.invitation_email(
              invitation: invitation,
              user: current_user
            ).deliver_now
          end
        end
      end
    end
  end
end
