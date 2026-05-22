# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class ApplicationController < Decidim::Admin::ApplicationController
          include NeedsPermission

          register_permissions(::Decidim::Volunteering::Institutions::Admin::ApplicationController,
                               ::Decidim::Volunteering::Institutions::Permissions,
                               ::Decidim::Admin::Permissions)

          def permission_class_chain
            ::Decidim.permissions_registry.chain_for(::Decidim::Volunteering::Institutions::Admin::ApplicationController)
          end
        end
      end
    end
  end
end
