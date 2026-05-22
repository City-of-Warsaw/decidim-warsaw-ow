# frozen_string_literal: true

module Decidim
  module Admin
    module Organization
      class ApplicationController < Decidim::Admin::ApplicationController
        register_permissions(::Decidim::Admin::Organization::ApplicationController,
                             ::Decidim::Admin::Organization::Permissions,
                             ::Decidim::Admin::Permissions)

        def permission_class_chain
          ::Decidim.permissions_registry.chain_for(::Decidim::Admin::Organization::ApplicationController)
        end
      end
    end
  end
end
