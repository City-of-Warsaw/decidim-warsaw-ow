# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OffersNewSubscriptionConfirmedMailer < Decidim::ApplicationMailer
        include Decidim::TranslationsHelper
        include ActionView::Helpers::SanitizeHelper
        include Decidim::ApplicationHelper

        helper Decidim::ResourceHelper
        helper Decidim::TranslationsHelper
        helper Decidim::ApplicationHelper

        ## EMAIL_SUBSKRYPCJA_POTWIERDZENIE
        def subscription_confirmed_email(subscription)
          I18n.with_locale(:pl) do
            @subscription = subscription
            @organization = subscription.organization
            @unsubscribe_url = unsubscribe_url(subscription.unsubscribe_token)
            @subscriber = subscription.subscriber
            email = @subscriber.email || @subscriber.user.email

            subject = I18n.t("subject", scope: "decidim.volunteering.offers.offers_subscription.mailer.offers_new_subscription_confirmed_mailer")
            mail(to: email, subject:)
          end
        end

        def unsubscribe_url(unsubscribe_token)
          "#{decidim_volunteering_offers.unsubscribe_offers_subscription_url(host: @organization.host)}?token=#{unsubscribe_token}"
        end
      end
    end
  end
end
