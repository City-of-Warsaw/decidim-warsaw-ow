# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        module Events
          class EventCancelMailer < Decidim::ApplicationMailer
            include Decidim::TranslationsHelper
            include ActionView::Helpers::SanitizeHelper
            include Decidim::ApplicationHelper

            helper Decidim::ResourceHelper
            helper Decidim::TranslationsHelper
            helper Decidim::ApplicationHelper

            # Send event cancellation notification to a volunteer
            # This email is mandatory and cannot be disabled by user preferences
            #
            # @param user [Decidim::User] the volunteer to notify
            # @param event [Decidim::Volunteering::Event] the cancelled event
            def notify_volunteer_by_email(user, event)
              @user = user
              with_user(@user) do
                @organization = event.organization
                @event = event
                @event_title = translated_attribute(event.title)

                subject = I18n.t("subject_volunteer", scope: "decidim.volunteering.events.mailer.event_cancel_mailer")
                mail(to: user.email, subject: subject)
              end
            end

            # Send event cancellation notification to an organizer
            # This email is mandatory and cannot be disabled by user preferences
            #
            # @param user [Decidim::User] the organizer to notify
            # @param event [Decidim::Volunteering::Event] the canceled event
            def notify_organizer_by_email(user, event)
              @user = user
              with_user(@user) do
                @organization = event.organization
                @event = event
                @event_title = translated_attribute(event.title)

                subject = I18n.t("subject_organizer", scope: "decidim.volunteering.events.mailer.event_cancel_mailer")
                mail(to: user.email, subject: subject)
              end
            end
          end
        end
      end
    end
  end
end
