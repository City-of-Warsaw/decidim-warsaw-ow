# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module AdminLog
        class EventResourceBasePresenter < Decidim::Log::BasePresenter

          private

          def event_presenter
            event_id = action_log.extra.dig("event", "id")
            @event_presenter ||= Decidim::Log::ResourcePresenter.new(Decidim::Volunteering::Event.find_by(id: event_id), h, action_log.extra["event"] || {})
          end

          def i18n_params
            super.merge(
              event_title: event_presenter.try(:present)
            )
          end
        end
      end
    end
  end
end
