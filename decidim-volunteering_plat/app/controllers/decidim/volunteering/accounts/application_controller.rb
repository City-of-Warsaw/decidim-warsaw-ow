# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      class ApplicationController < Decidim::ApplicationController
        include NeedsPermission

        before_action :authenticate_user!

        register_permissions(::Decidim::Volunteering::Accounts::ApplicationController,
                             ::Decidim::Volunteering::Accounts::Permissions,
                             ::Decidim::Permissions)
        def permission_class_chain
          ::Decidim.permissions_registry.chain_for(::Decidim::Volunteering::Accounts::ApplicationController)
        end

        def permission_scope
          :public
        end
      end
    end
  end
end
