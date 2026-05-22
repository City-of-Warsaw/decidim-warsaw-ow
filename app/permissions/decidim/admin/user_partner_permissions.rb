# frozen_string_literal: true

module Decidim
  module Admin
    class UserPartnerPermissions < Decidim::DefaultPermissions
      def permissions
        return permission_action unless user_partner?

        allow! if read_admin_dashboard_action?
        allow! if permission_action.subject == :editor_image

        permission_action
      end

      private

      def user_partner?
        user && !user.admin? && user.partner?
      end

      def read_admin_dashboard_action?
        permission_action.subject == :admin_dashboard &&
          permission_action.action == :read
      end

      def organization
        @organization ||= context.fetch(:organization, nil) || context.fetch(:current_organization, nil)
      end
    end
  end
end
