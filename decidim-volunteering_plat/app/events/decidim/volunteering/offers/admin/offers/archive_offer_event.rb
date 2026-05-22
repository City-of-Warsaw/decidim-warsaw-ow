# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module Offers
          # Event triggered when an offer is archived by an organizer
          # This notifies volunteers that activities for the offer have been completed
          class ArchiveOfferEvent < Decidim::Events::SimpleEvent
            def notification_title
              I18n.t(
                "decidim.admin.volunteering.offers.notifications.archive_offer.title_and_body",
                title: title_text,
                body: body_text
              )
            end

            private

            def title_text
              I18n.t("decidim.admin.volunteering.offers.notifications.archive_offer.title")
            end

            def body_text
              I18n.t(
                "decidim.admin.volunteering.offers.notifications.archive_offer.body",
                offer_title: prepared_offer_title
              )
            end

            def prepared_offer_title
              title = extra[:offer_title] || resource.title
              content_tag(:q, translated_attribute(title), class: "font-bold")
            end
          end
        end
      end
    end
  end
end
