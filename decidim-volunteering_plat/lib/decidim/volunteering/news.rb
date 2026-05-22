# frozen_string_literal: true
require "decidim/volunteering/news/engine"
require "decidim/volunteering/news/admin"
require "decidim/volunteering/news/admin_engine"

module Decidim
  module Volunteering
    module News
      include ActiveSupport::Configurable

      config_accessor :news_max_days_in_trash do
        Decidim::Env.new("NEWS_MAX_DAYS_IN_TRASH", 60).to_i.days
      end
    end
  end
end
