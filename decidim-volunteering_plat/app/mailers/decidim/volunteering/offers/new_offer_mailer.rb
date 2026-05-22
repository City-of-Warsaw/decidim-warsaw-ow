# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class NewOfferMailer < Decidim::ApplicationMailer
        MAX_OFFERS_IN_EMAIL = 20

        ## EMAIL_SUBSKRYPCJA_OFERT_NZ
        def send_daily_digest_to_subscriber(subscription, offers)
          I18n.with_locale(:pl) do
            @all_offers = offers
            @total_count = offers.size
            @offers = offers.first(MAX_OFFERS_IN_EMAIL)
            @has_more = @total_count > MAX_OFFERS_IN_EMAIL
            @remaining_count = @has_more ? @total_count - MAX_OFFERS_IN_EMAIL : 0

            @organization = subscription.organization
            @unsubscribe_link = unsubscribe_link(subscription.unsubscribe_token)
            @offers_list_url = decidim_volunteering_offers.individuals_offers_url(host: @organization.host)

            @subscription = subscription
            @subscriber = subscription.subscriber
            @subscriber_email = @subscriber.email || @subscriber.user.email

            subject = I18n.t("daily_digest_subject",
                             scope: "decidim.volunteering.offers.mailer.new_offer",
                             count: @total_count)

            mail(to: @subscriber_email, subject:)
          end
        end

        private

        def unsubscribe_link(unsubscribe_token)
          "#{decidim_volunteering_offers.unsubscribe_offers_subscription_url(host: @organization.host)}?token=#{unsubscribe_token}"
        end
      end
    end
  end
end
