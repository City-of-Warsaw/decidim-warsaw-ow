# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        module Events
          # Mailer to send upcoming partner event reminders to registered users
          # Sends notification 48h before event starts
          class PartnerEventReminderMailer < Decidim::ApplicationMailer
            include Decidim::TranslationsHelper
            include ActionView::Helpers::SanitizeHelper
            include Decidim::ApplicationHelper

            helper Decidim::ResourceHelper
            helper Decidim::TranslationsHelper
            helper Decidim::ApplicationHelper

            # Sends upcoming partner event reminder to a user 48h before event starts
            # This email can be disabled by user in notification preferences
            #
            # @param user [Decidim::User] The user to notify (volunteer or organizer)
            # @param event [Decidim::Volunteering::Event] The event starting soon
            # EMAIL_WYDARZENIE_NADCHODZĄCE_W_O
            def send_partner_event_reminder(user, event)
              return unless user
              return unless event

              @user = user
              @event = event
              @organization = event.organization
              @event_title = translated_attribute(event.title)

              with_user(@user) do
                subject = I18n.t(
                  "subject",
                  scope: "decidim.volunteering.events.mailer.partner_event_reminder"
                )

                mail(to: @user.email, subject: subject)
              end
            end
          end
        end
      end
    end
  end
end
