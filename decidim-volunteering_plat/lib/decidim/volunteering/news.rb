# frozen_string_literal: true
require "decidim/volunteering/news/engine"
require "decidim/volunteering/news/admin"
require "decidim/volunteering/news/admin_engine"

module Decidim
  module Volunteering
    module News
      class << self
        def config = self

        def configure
          yield self
        end

        def news_max_days_in_trash
          return @news_max_days_in_trash if defined?(@news_max_days_in_trash)

          Decidim::Env.new("NEWS_MAX_DAYS_IN_TRASH", 60).to_i.days
        end

        def news_max_days_in_trash=(value)
          @news_max_days_in_trash = value
        end
      end
    end
  end
end
