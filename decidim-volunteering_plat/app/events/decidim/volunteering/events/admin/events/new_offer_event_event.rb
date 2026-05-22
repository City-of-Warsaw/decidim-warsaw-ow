# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        module Events
          # Event triggered when a new offer event is created and made available to volunteers
          # This notifies volunteers who match the event's targeting criteria
          # 
          # IMPORTANT: This event uses the parent offer as resource (not the offer_event)
          # to avoid cascade deletion if the offer_event is deleted.
          # Event and offer titles are passed via extra hash.
          class NewOfferEventEvent < Decidim::Events::SimpleEvent
            # Returns the notification title with the event name and offer name
            def notification_title
              I18n.t(
                "decidim.volunteering.events.notifications.new_offer_event.title_and_body",
                title: title_text,
                body: body_text
              )
            end

            private

            def title_text
              I18n.t("decidim.volunteering.events.notifications.new_offer_event.title")
            end

            def body_text
              I18n.t(
                "decidim.volunteering.events.notifications.new_offer_event.body",
                event_name: prepared_event_name,
                offer_title: prepared_offer_title
              )
            end

            # Formats the event name for display in notification
            # Uses extra data to avoid dependency on potentially deleted offer_event
            def prepared_event_name
              title = extra[:offer_event_title] || resource.title
              content_tag(:q, translated_attribute(title), class: "font-bold")
            end

            # Formats the offer title for display in notification
            # Uses extra data for consistency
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
