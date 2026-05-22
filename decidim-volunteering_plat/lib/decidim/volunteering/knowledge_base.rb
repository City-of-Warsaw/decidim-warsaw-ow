# frozen_string_literal: true

require "decidim/volunteering/knowledge_base/admin"
require "decidim/volunteering/knowledge_base/engine"
require "decidim/volunteering/knowledge_base/admin_engine"

module Decidim
  module Volunteering
    module KnowledgeBase
      include ActiveSupport::Configurable

      config_accessor :knowledge_base_max_days_in_trash do
        Decidim::Env.new("KNOWLEDGE_BASE_MAX_DAYS_IN_TRASH", 60).to_i.days
      end
    end
  end
end
