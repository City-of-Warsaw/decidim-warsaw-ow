# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # This controller is the abstract class from which all other controllers of
        # this engine inherit.
        class ApplicationController < Decidim::Admin::ApplicationController
          include Decidim::Volunteering::Offers::Admin::OfferBreadcrumbs

          helper Decidim::VolunteeringPlat::BulkSelectionBarHelper
          helper VolunteeringPlat::DecidimJsMessagesHelper
          helper Decidim::Volunteering::Offers::Admin::TargetGroupRecipientsPreviewHelper

          register_permissions(::Decidim::Volunteering::Offers::Admin::ApplicationController,
                               ::Decidim::Volunteering::Offers::Permissions,
                               ::Decidim::Admin::Permissions)

          def permission_class_chain
            ::Decidim.permissions_registry.chain_for(::Decidim::Volunteering::Offers::Admin::ApplicationController)
          end
        end
      end
    end
  end
end
