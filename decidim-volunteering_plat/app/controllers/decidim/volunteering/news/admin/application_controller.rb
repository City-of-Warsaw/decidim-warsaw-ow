# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class ApplicationController < Decidim::Admin::ApplicationController
          include NeedsPermission

          register_permissions(::Decidim::Volunteering::News::Admin::ApplicationController,
                               ::Decidim::Volunteering::News::Permissions,
                               ::Decidim::Admin::Permissions)

          def permission_class_chain
            ::Decidim.permissions_registry.chain_for(::Decidim::Volunteering::News::Admin::ApplicationController)
          end
        end
      end
    end
  end
end
