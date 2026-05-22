# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class ApplicationAcceptedMailer < Decidim::ApplicationMailer
          include Decidim::TranslationsHelper
          include ActionView::Helpers::SanitizeHelper
          include Decidim::ApplicationHelper

          helper Decidim::ResourceHelper
          helper Decidim::TranslationsHelper
          helper Decidim::ApplicationHelper

          def send_application_accepted_email_to_volunteer(application)
            @user = application.user
            with_user(@user) do
              @organization = @user.organization
              @offer = application.offer
              @application = application
              subject = I18n.t("subject", scope: "decidim.volunteering.offers.mailer.application_accepted")
              mail(to: application.user.email, subject:)
            end
          end
        end
      end
    end
  end
end
