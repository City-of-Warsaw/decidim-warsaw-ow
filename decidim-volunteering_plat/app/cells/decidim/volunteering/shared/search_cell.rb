# frozen_string_literal: true

module Decidim
  module Volunteering
    module Shared
      class SearchCell < Decidim::ViewModel

        def label
          options[:label]
        end

        def name
          options[:name]
        end

        def placeholder
          options[:placeholder]
        end

        def submit_aria_label
          options.dig(:submit_options, :aria_label) || t("decidim.search.term_input_placeholder")
        end

        def value
          options[:value]
        end
      end
    end
  end
end
