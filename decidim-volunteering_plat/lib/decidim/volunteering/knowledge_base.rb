# frozen_string_literal: true

require "decidim/volunteering/knowledge_base/admin"
require "decidim/volunteering/knowledge_base/engine"
require "decidim/volunteering/knowledge_base/admin_engine"

module Decidim
  module Volunteering
    module KnowledgeBase
      class << self
        def config = self

        def configure
          yield self
        end

        def knowledge_base_max_days_in_trash
          return @knowledge_base_max_days_in_trash if defined?(@knowledge_base_max_days_in_trash)

          Decidim::Env.new("KNOWLEDGE_BASE_MAX_DAYS_IN_TRASH", 60).to_i.days
        end

        def knowledge_base_max_days_in_trash=(value)
          @knowledge_base_max_days_in_trash = value
        end
      end
    end
  end
end
