# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        module Events
          # Event triggered when someone registers for a partner's event
          # This notifies the partner about the new registration
          # 
          # IMPORTANT: Uses event as resource (not event_application) to avoid cascade deletion
          # SYSTEM_WYDARZENIA_NOWE_P
          class NewEventRegistrationEvent < Decidim::Events::SimpleEvent
            def notification_title
              title_text = I18n.t("decidim.volunteering.events.notifications.new_event_registration.title")
              body_text = I18n.t(
                "decidim.volunteering.events.notifications.new_event_registration.body",
                event_name: prepared_event_name_plain
              )

              ("<p><strong>#{title_text}</strong></p><p>#{body_text}</p>").html_safe
            end

            # Disable automatic email sending - only system notifications
            def email_subject
              false
            end

            private

            def prepared_event_name_plain
              title = extra[:event_title] || resource.title
              translated_attribute(title)
            end
          end
        end
      end
    end
  end
end
