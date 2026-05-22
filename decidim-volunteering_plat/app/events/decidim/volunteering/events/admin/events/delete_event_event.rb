# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        module Events
          # Event triggered when an offer event or its block is deleted
          # This notifies volunteers who were registered for the deleted event/block
          # 
          # IMPORTANT: This event uses the parent offer as resource (not the deleted event)
          # because the event is deleted and cascade deletion would remove all notifications.
          # The deleted event's title is passed via extra[:deleted_event_title]
          class DeleteEventEvent < Decidim::Events::SimpleEvent

            # Disable automatic email sending since we use a dedicated mailer
            # (OfferEventDeleteMailer) with custom formatting
            # Returning false prevents Decidim from sending email for this event
            def email_subject
              false
            end

            # Returns the notification title with title and body combined
            def notification_title
              I18n.t(
                "decidim.volunteering.events.notifications.delete_event.title_and_body",
                title: title_text,
                body: body_text
              )
            end

            # Override resource_title to use the deleted event's title from extra data
            # Properly translates the title hash to string for current locale
            def resource_title
              if extra[:deleted_event_title].present?
                title = extra[:deleted_event_title]
                # If title is a hash (multilingual), extract value for current locale
                return translated_attribute(title) if title.is_a?(Hash)
                return title
              end

              # Fallback to resource title if extra data not available
              translated_attribute(resource.title)
            end

            # Override resource_path to return nil since deleted events don't have a public URL
            def resource_path
              nil
            end

            # Override resource_url to return nil since deleted events don't have a public URL
            def resource_url
              nil
            end

            private

            def title_text
              I18n.t("decidim.volunteering.events.notifications.delete_event.title")
            end

            def body_text
              I18n.t(
                "decidim.volunteering.events.notifications.delete_event.body",
                event_name: prepared_event_name
              )
            end

            def prepared_event_name
              title = extra[:deleted_event_title] || resource.title
              translated_title = title.is_a?(Hash) ? translated_attribute(title) : title
              content_tag(:q, translated_title, class: "font-bold")
            end
          end
        end
      end
    end
  end
end
