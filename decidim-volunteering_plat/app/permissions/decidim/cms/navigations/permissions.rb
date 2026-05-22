# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class Permissions < Decidim::DefaultPermissions
        def permissions
          return permission_action if permission_action.scope != :admin
          return permission_action unless user&.admin?

          allow! if can_access?
          allow! if permission_action.subject == :menus && user.admin?
          allow! if permission_action.subject == :knowledge && user.admin?
          allow! if permission_action.subject == :knowledge_item && user.admin?
          allow! if permission_action.subject == :admin_dashboard && permission_action.action == :read && user.admin?

          permission_action
        end

        def can_access?
          (permission_action.subject == :menus || permission_action.subject == :knowledge) &&
            permission_action.action == :read
        end
      end
    end
  end
end
