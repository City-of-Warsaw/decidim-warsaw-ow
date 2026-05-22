# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      class NewsSearchCardCell < Decidim::ViewModel

        alias news model

        def show
          render
        end

        def news_path(news)
          decidim_volunteering_news.news_path(news)
        end

        def news_image(news)
          return if news.attached_uploader(:featured_image).blank?

          news.attached_uploader(:featured_image).variant_url(:search_results_icon)
        end
      end
    end
  end
end
