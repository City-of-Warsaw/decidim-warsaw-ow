# frozen_string_literal: true

module Decidim
  module RestApi
    module Admin
      # This controller is the abstract class from which all other controllers of
      # this engine inherit.
      #
      # Note that it inherits from `Decidim::Admin::ApplicationController`, which
      # override its layout and provide all kinds of useful methods.
      class ApplicationController < Decidim::Admin::ApplicationController

        include NeedsPermission

        register_permissions(::Decidim::RestApi::Admin::Permissions,
                             ::Decidim::Admin::Permissions,
                             ::Decidim::Permissions
        )

        def permission_class_chain
          [::Decidim::RestApi::Admin::Permissions] + super
        end

        def user_not_authorized_path
          decidim_admin.root_path
        end

        def user_has_no_permission_path
          decidim_admin.root_path
        end
      end
    end
  end
end
