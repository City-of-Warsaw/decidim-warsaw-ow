# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class EventMapCell < Decidim::ViewModel
        include Decidim::MapHelper

        alias address model
      end
    end
  end
end
