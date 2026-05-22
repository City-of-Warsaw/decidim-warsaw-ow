# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module Offers
          # Event triggered when a volunteer's application status is updated
          # This notifies the volunteer about the status change in their offer application
          class VolunteerStatusUpdateEvent < Decidim::Events::SimpleEvent
            def notification_title
              I18n.t(
                "decidim.admin.volunteering.offers.notifications.volunteer_status_update.title_and_body",
                title: title_text,
                body: body_text
              )
            end

            private

            def title_text
              I18n.t("decidim.admin.volunteering.offers.notifications.volunteer_status_update.title")
            end

            def body_text
              I18n.t(
                "decidim.admin.volunteering.offers.notifications.volunteer_status_update.body",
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
