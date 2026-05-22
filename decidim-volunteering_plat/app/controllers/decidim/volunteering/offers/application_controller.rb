# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class ApplicationController < Decidim::ApplicationController
        include NeedsPermission

        register_permissions(::Decidim::Volunteering::Offers::ApplicationController,
                             ::Decidim::Volunteering::Offers::Permissions,
                             ::Decidim::Permissions)

        def permission_class_chain
          ::Decidim.permissions_registry.chain_for(::Decidim::Volunteering::Offers::ApplicationController)
        end

        def permission_scope
          :public
        end
      end
    end
  end
end
