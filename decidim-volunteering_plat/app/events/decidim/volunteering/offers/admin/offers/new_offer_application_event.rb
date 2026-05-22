# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module Offers
          # Event triggered when a new application is submitted to an offer
          # This notifies the organizers of the offer
          class NewOfferApplicationEvent < Decidim::Events::SimpleEvent
            def notification_title
              I18n.t(
                "decidim.admin.volunteering.offers.notifications.new_offer_application.title_and_body",
                title: title_text,
                body: body_text
              )
            end

            private

            def title_text
              I18n.t("decidim.admin.volunteering.offers.notifications.new_offer_application.title")
            end

            def body_text
              I18n.t(
                "decidim.admin.volunteering.offers.notifications.new_offer_application.body",
                offer_title: prepared_offer_title
              )
            end

            def prepared_offer_title
              content_tag(:q, translated_attribute(resource.offer.title), class: "font-bold")
            end
          end
        end
      end
    end
  end
end
