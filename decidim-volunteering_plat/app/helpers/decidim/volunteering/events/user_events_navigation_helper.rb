# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module UserEventsNavigationHelper
        extend ActiveSupport::Concern

        # Returns count of active events for current user
        def active_count
          event_applications.select { |application| application.event.event_status == "active" }.count
        end

        # Returns count of archived events for current user
        def archived_count
          event_applications.reject { |application| application.event.event_status == "active" }.count
        end

        # Returns count of unread messages for current user
        def unread_user_messages_count
          @unread_user_messages_count ||= Decidim::Volunteering::Messaging::Message
            .joins(:message_recipients)
            .where(
              organization: current_organization,
              scope: 'event',
              message_recipients: { 
                decidim_recipient_id: current_user.id,
                read_at: nil 
              }
            )
            .where.not(decidim_sender_id: current_user.id)
            .count
        end

        # Returns event applications for current user
        def event_applications
          @event_applications ||= Decidim::Volunteering::Events::EventApplication
            .where(user: current_user)
            .includes(:event)
            .order("decidim_volunteering_events.event_start_date")
        end
      end
    end
  end
end
