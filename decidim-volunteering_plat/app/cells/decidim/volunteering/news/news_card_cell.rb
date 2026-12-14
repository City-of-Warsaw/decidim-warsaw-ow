# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      class NewsCardCell < Decidim::ViewModel

        alias news model

        def news_card_title(options = nil, &block)
          content_tag(title_heading_level, nil, options, false, &block)
        end

        def title_heading_level
          options[:title_heading_level] || "h2"
        end

        def highlighted?
          options[:highlighted].present?
        end
      end
    end
  end
end
