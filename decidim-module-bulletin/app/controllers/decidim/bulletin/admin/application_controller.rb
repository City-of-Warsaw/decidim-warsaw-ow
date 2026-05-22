# frozen_string_literal: true

module Decidim
  module Bulletin
    module Admin

      class ApplicationController < Decidim::Admin::ApplicationController
        include NeedsPermission
        before_action :check_permissions
   
        private

        register_permissions(::Decidim::Bulletin::Admin::Permissions,
                             ::Decidim::Admin::Permissions,
                             ::Decidim::Permissions
        )

        def permission_class_chain
          [::Decidim::Bulletin::Admin::Permissions] + super
        end

        def user_not_authorized_path
          decidim_admin.root_path
        end

        def user_has_no_permission_path
          decidim_admin.root_path
        end

        def add_breadcrumb_item(label, path)
          # Implement breadcrumb logic or leave empty if not needed
          @breadcrumb_items ||= []
          @breadcrumb_items << { label: label, url: path }
        end

        def check_permissions
          enforce_permission_to :manage, :bulletin
        end
      end
    end
  end
end
