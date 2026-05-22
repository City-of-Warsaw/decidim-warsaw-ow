# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      class ApplicationController < Decidim::ApplicationController
        include NeedsPermission

        register_permissions(::Decidim::Volunteering::News::ApplicationController,
                             ::Decidim::Volunteering::News::Permissions,
                             ::Decidim::Permissions)

        def permission_class_chain
          ::Decidim.permissions_registry.chain_for(::Decidim::Volunteering::News::ApplicationController)
        end

        def permission_scope
          :public
        end
      end
    end
  end
end
