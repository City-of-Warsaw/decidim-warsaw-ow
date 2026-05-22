# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Log
        class EventApplicationPresenter < Decidim::Log::ResourcePresenter

          def present_resource_name
            if event.present?
              event.presenter.title
            else
              super
            end
          end

          private

          def event
            return resource.event if resource&.event.present?

            Decidim::Volunteering::Event.find_by(id: extra.dig("event", "id"))
          end
        end
      end
    end
  end
end
