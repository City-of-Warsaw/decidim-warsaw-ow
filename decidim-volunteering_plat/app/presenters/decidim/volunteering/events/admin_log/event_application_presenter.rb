# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module AdminLog
        class EventApplicationPresenter < EventResourceBasePresenter

          private

          def action_string
            case action
            when "create", "delete"
              "decidim.volunteering.events.admin_log.event_application.#{action}"
            else
              super
            end
          end
        end
      end
    end
  end
end
