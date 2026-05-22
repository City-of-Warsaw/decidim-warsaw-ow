# frozen_string_literal: true

module Decidim
  module Volunteering
    module Shared
      module WhyJoinUs
        class CompletedEventsCell < Decidim::ViewModel

          def show
            cell "decidim/volunteering/shared/why_join_us_card", { counter: events, counter_text: t("counter_text", scope:), subtext: t("subtext", scope:) }
          end

          def scope
            "decidim.volunteering.content_blocks.why_join_us.events"
          end

          def events
            @events ||= Decidim::Volunteering::Event
                          .event_status_archived
                          .where(organization: current_organization)
                          .count + completed_events
          end

          def completed_events
            options[:completed_events] || 0
          end
        end
      end
    end
  end
end
