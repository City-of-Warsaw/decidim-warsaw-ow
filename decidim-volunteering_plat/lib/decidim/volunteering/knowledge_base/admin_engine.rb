# frozen_string_literal: true

require "decidim/volunteering/knowledge_base/menu"

module Decidim
  module Volunteering
    module KnowledgeBase
      class AdminEngine < ::Rails::Engine
        isolate_namespace Decidim::Volunteering::KnowledgeBase::Admin

        paths["db/migrate"] = nil
        paths["lib/tasks"] = nil

        initializer "decidim_volunteering_knowledge_base.admin_menu" do
          Decidim::Volunteering::KnowledgeBase::Menu.register_knowledge_base_menu!
        end

        def load_seed
          nil
        end
      end
    end
  end
end
