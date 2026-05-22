# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OffersNewSubscriptionMailer < Decidim::ApplicationMailer
        include Decidim::TranslationsHelper
        include ActionView::Helpers::SanitizeHelper
        include Decidim::ApplicationHelper

        helper Decidim::ResourceHelper
        helper Decidim::TranslationsHelper
        helper Decidim::ApplicationHelper

        ## EMAIL_SUBSKRYPCJA_POTWIERDZENIE_NZ
        def send_create_subscription(subscription)
          I18n.with_locale(:pl) do
            @subscription = subscription
            @organization = subscription.organization
            @confirmation_link = confirmation_link(subscription.confirmation_token)
            @subscriber = subscription.subscriber
            email = @subscriber.email || @subscriber.user.email

            subject = I18n.t("subject", scope: "decidim.volunteering.offers.offers_subscription.mailer.offers_new_subscription_mailer")
            mail(to: email, subject:)
          end
        end

        def confirmation_link(confirmation_token)
          "#{decidim_volunteering_offers.confirm_offers_subscription_url(host: @organization.host)}?token=#{confirmation_token}"
        end
      end
    end
  end
end
