# frozen_string_literal: true

module Decidim
  module RestApi
    module Admin
      class Permissions < Decidim::DefaultPermissions
        def permissions
          return permission_action if permission_action.scope != :admin || permission_action.subject != :rest_api

          allow! if user.admin?

          permission_action
        end
      end
    end
  end
end
