# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class ApplicationController < Decidim::ApplicationController
        include NeedsPermission

        register_permissions(::Decidim::Volunteering::Events::ApplicationController,
                             ::Decidim::Volunteering::Events::Permissions,
                             ::Decidim::Permissions)

        def permission_class_chain
          ::Decidim.permissions_registry.chain_for(::Decidim::Volunteering::Events::ApplicationController)
        end

        def permission_scope
          :public
        end
      end
    end
  end
end
