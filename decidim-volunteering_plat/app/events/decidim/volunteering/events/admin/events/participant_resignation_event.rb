# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        module Events
          # Event triggered when a volunteer or organizer withdraws from a partner's event
          # This notifies the partner about the participant withdrawal
          # 
          # IMPORTANT: Uses event as resource (not event_application or registration) to avoid cascade deletion
          # SYSTEM_WYDARZENIA_REZYGNACJA_P
          class ParticipantResignationEvent < Decidim::Events::SimpleEvent
            def notification_title
              title_text = I18n.t("decidim.volunteering.events.notifications.participant_resignation.title")
              body_text = I18n.t(
                "decidim.volunteering.events.notifications.participant_resignation.body",
                participant_type: participant_type_text,
                event_name: prepared_event_name_plain
              )

              ("<p><strong>#{title_text}</strong></p><p>#{body_text}</p>").html_safe
            end

            # Disable automatic email sending - only system notifications
            def email_enabled?
              false
            end

            private

            def prepared_event_name_plain
              title = extra[:event_title] || resource.title
              translated_attribute(title)
            end

            def participant_type_text
              if resource.volunteer_event?
                I18n.t("decidim.volunteering.events.notifications.participant_resignation.volunteers")
              elsif resource.organizer_event?
                I18n.t("decidim.volunteering.events.notifications.participant_resignation.organizers")
              else
                I18n.t("decidim.volunteering.events.notifications.participant_resignation.participants")
              end
            end
          end
        end
      end
    end
  end
end
