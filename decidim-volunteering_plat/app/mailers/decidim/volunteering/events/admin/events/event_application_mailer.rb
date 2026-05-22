# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        module Events
          # Mailer for event application notifications
          class EventApplicationMailer < Decidim::ApplicationMailer
            include Decidim::TranslationsHelper
            include ActionView::Helpers::SanitizeHelper
            include Decidim::ApplicationHelper

            helper Decidim::ResourceHelper
            helper Decidim::TranslationsHelper
            helper Decidim::ApplicationHelper

            # Discard jobs when EventApplication record is deleted before email is sent
            # This prevents ActiveJob::DeserializationError when applications are withdrawn
            rescue_from ActiveJob::DeserializationError do |exception|
              # Log the error for debugging purposes
              Rails.logger.warn("EventApplicationMailer: Skipping email delivery - #{exception.message}")
            end

            # Sends notification to partner about new event application
            #
            # @param partner [Decidim::User] Event organizer/partner
            # @param event_application [Decidim::Volunteering::Events::EventApplication] Application to event
            def send_new_event_application_to_partner(partner, event_application)
              return unless partner
              return unless event_application

              @partner = partner
              @event_application = event_application
              @event = event_application.event
              @organization = @event.organization
              @event_title = translated_attribute(@event.title)
              @admin_event_url = decidim_admin_volunteering_events.event_participants_url(@event, host: @organization.host)

              with_user(@partner) do
                subject = I18n.t("subject", scope: "decidim.volunteering.events.mailer.partner_new_event_application")
                mail(to: @partner.email, subject: subject)
              end
            end

            # Sends confirmation to volunteer about their event application submission
            # This email is mandatory and cannot be disabled by user preferences
            #
            # @param volunteer [Decidim::User] Volunteer who submitted application
            # @param event_application [Decidim::Volunteering::Events::EventApplication] Application to event
            def send_event_application_confirmation_to_volunteer(volunteer, event_application)
              return unless volunteer
              return unless event_application

              @volunteer = volunteer
              @event_application = event_application
              @event = event_application.event
              @organization = @event.organization
              @event_title = translated_attribute(@event.title)
              @user_events_url = decidim_volunteering_events.active_user_events_url(host: @organization.host)

              with_user(@volunteer) do
                subject = I18n.t("subject", scope: "decidim.volunteering.events.mailer.volunteer_event_application_confirmation")
                mail(to: @volunteer.email, subject: subject)
              end
            end
          end
        end
      end
    end
  end
end
