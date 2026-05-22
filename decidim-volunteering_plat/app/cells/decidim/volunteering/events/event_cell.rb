# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class EventCell < Decidim::ViewModel

        def show
          cell card_size, model, options
        end

        private

        def card_size
          "decidim/volunteering/events/event_s"
        end
      end
    end
  end
end
