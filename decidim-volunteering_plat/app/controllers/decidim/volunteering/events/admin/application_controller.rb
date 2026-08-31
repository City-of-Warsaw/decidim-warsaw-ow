# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        class ApplicationController < Decidim::Admin::ApplicationController
          helper Decidim::VolunteeringPlat::BulkSelectionBarHelper

          register_permissions(::Decidim::Volunteering::Events::Admin::ApplicationController,
                               ::Decidim::Volunteering::Events::Permissions,
                               ::Decidim::Admin::Permissions)

          def permission_class_chain
            ::Decidim.permissions_registry.chain_for(::Decidim::Volunteering::Events::Admin::ApplicationController)
          end
        end

      end
    end
  end
end
