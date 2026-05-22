# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        class EventsStatusUpdateJob < ApplicationJob
          queue_as :default

          def perform(*args)
            events = Decidim::Volunteering::Event.event_status_active.where("event_end_date <= :current_time", current_time: Time.zone.now)

            events.each do |event|
              event.update!(event_status: Event::EVENT_STATUS_ARCHIVED)
            end

            Rails.logger.info "[EventsStatusUpdateJob] Archived #{events.size} expired events." if events.any?
          end
        end
      end
    end
  end
end
