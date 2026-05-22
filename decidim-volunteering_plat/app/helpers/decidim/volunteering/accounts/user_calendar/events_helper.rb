# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      module UserCalendar
        module EventsHelper

          def group_events_by_date(user_registrations)
            user_registrations.group_by { |reg| reg.offer_event_block.start_at.to_date }
          end
        end
      end
    end
  end
end
