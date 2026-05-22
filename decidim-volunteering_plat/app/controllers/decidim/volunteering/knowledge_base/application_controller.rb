# frozen_string_literal: true

module Decidim
  module Volunteering
    module KnowledgeBase
      class ApplicationController < Decidim::ApplicationController
        include NeedsPermission

        register_permissions(::Decidim::Volunteering::KnowledgeBase::ApplicationController,
                             ::Decidim::Volunteering::KnowledgeBase::Permissions,
                             ::Decidim::Permissions)
        def permission_class_chain
          ::Decidim.permissions_registry.chain_for(::Decidim::Volunteering::KnowledgeBase::ApplicationController)
        end

        def permission_scope
          :public
        end
      end
    end
  end
end
