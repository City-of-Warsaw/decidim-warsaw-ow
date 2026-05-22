# frozen_string_literal: true

module Decidim
  module RestApi
    class Permissions < Decidim::DefaultPermissions
      def permissions

        return Admin::Permissions.new(user, permission_action, context).permissions if permission_action.scope == :admin

        permission_action
      end
    end
  end
end
