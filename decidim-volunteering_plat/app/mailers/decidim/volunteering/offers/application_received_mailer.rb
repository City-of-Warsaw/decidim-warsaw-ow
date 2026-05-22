# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class ApplicationReceivedMailer < Decidim::ApplicationMailer
        include Decidim::TranslationsHelper

        helper Decidim::ResourceHelper
        helper Decidim::TranslationsHelper

        def send_application_received_email_to_volunteer(application)
          @application = application
          @offer = application.offer
          @organization = @offer.organization

          recipient_email = application.email.presence || application.contact_email.presence || application.user&.email

          return unless recipient_email.present?

          if application.user
            with_user(application.user) do
              subject = I18n.t("subject", scope: "decidim.volunteering.offers.mailer.application_received")
              mail(to: recipient_email, subject:)
            end
          else
            subject = I18n.t("subject", scope: "decidim.volunteering.offers.mailer.application_received")
            mail(to: recipient_email, subject:)
          end
        end
      end
    end
  end
end
