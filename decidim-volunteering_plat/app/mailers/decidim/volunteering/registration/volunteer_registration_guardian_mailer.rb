# frozen_string_literal: true

module Decidim
  module Volunteering
    module Registration
      class VolunteerRegistrationGuardianMailer < Decidim::ApplicationMailer

        def confirmation_email(guardian_email:, user:, token:, organization:, first_name:, last_name:)
          @user = user
          @organization = organization
          @token = token
          @guardian_email = guardian_email
          @volunteer_full_name = "#{first_name} #{last_name}"
          @volunteer_first_name = first_name

          I18n.with_locale(:pl) do
            subject = I18n.t("subject", scope: "decidim.volunteering.registration.guardian_mailer.confirmation")

            mail(to: @guardian_email, subject: subject)
          end
        end

        def guardian_consent_confirmed_email(user:, organization:)
          @user = user
          @organization = organization
          @active_offers_count = Decidim::Volunteering::Offer
                                   .where(organization: organization)
                                   .where(status: [:active])
                                   .individual_offer
                                   .count

          I18n.with_locale(:pl) do
            subject = I18n.t("subject", scope: "decidim.volunteering.registration.guardian_mailer.consent_confirmed")

            mail(to: @user.email, subject: subject)
          end
        end
      end
    end
  end
end
