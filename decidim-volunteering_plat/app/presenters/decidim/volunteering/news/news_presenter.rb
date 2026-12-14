# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      class NewsPresenter < Decidim::ResourcePresenter

        def title(html_escape: false, all_locales: false)
          return unless news

          super news.title, html_escape, all_locales
        end

        delegate_missing_to :news

        private

        def news
          __getobj__
        end
      end
    end
  end
end
