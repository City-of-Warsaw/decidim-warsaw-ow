# frozen_string_literal: true

module Decidim
  module Volunteering
    module Shared
      class SearchMessagesCountCell < Decidim::ViewModel

        def message
          options[:message] || t("messages.search.results_count", count: @model.total_count, scope: "decidim.volunteering.messaging")
        end
      end
    end
  end
end
