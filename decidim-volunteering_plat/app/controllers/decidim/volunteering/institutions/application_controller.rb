# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      class ApplicationController < Decidim::ApplicationController
        include NeedsPermission

        register_permissions(::Decidim::Volunteering::Institutions::ApplicationController,
                             ::Decidim::Volunteering::Institutions::Permissions,
                             ::Decidim::Permissions)

        def permission_class_chain
          ::Decidim.permissions_registry.chain_for(::Decidim::Volunteering::Institutions::ApplicationController)
        end
      end
    end
  end
end
