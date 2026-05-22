# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module AdminLog
        class EventPresenter < Decidim::Log::BasePresenter

          private

          def action_string
            case action
            when "cancel", "create", "publish", "unpublish", "update", "duplicate", "destroy"
              "decidim.volunteering.events.admin_log.event.#{action}"
            else
              super
            end
          end
        end
      end
    end
  end
end
