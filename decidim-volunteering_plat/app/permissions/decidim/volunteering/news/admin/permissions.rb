# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class Permissions < Decidim::DefaultPermissions
          def self.admin_menu_entry_allowed?(user, action, subject)
            return unless user

            permission_action = Decidim::PermissionAction.new(scope: :admin, action:, subject:)

            new(user, permission_action).permissions.allowed?
          end

          def permissions

            return permission_action unless [:knowledge_base, :news, :news_list, :news_archived_list].member?(permission_action.subject)

            if user.admin?
              allow!
              return permission_action
            end

            permission_action
          end
        end
      end
    end
  end
end
