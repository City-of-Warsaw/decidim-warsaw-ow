# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        module Events
          # Event triggered when an event is canceled
          # This notifies all users (volunteers and organizers) who were registered for the event
          # CANCEL_EVENT
          class CancelEventEvent < Decidim::Events::SimpleEvent

            def notification_title
              title_text = I18n.t("decidim.volunteering.events.notifications.cancel_event.title")
              body_text = I18n.t(
                "decidim.volunteering.events.notifications.cancel_event.body",
                event_name: prepared_event_name_plain
              )

              ("<p><strong>#{title_text}</strong></p><p>#{body_text}</p>").html_safe
            end

            # Disable automatic email sending - only system notifications
            def email_subject
              false
            end

            def email_intro
              nil
            end

            def email_outro
              nil
            end

            # Override resource_path to return nil since cancelled events don't have a public URL
            def resource_path
              nil
            end

            # Override resource_url to return nil since cancelled events don't have a public URL
            def resource_url
              nil
            end

            private

            def prepared_event_name_plain
              translated_attribute(resource.title)
            end
          end
        end
      end
    end
  end
end
