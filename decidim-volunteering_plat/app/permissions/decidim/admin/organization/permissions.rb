# frozen_string_literal: true

module Decidim
  module Admin
    module Organization
      class Permissions < Decidim::DefaultPermissions

        def self.admin_menu_entry_allowed?(user, action, subject)
          return unless user

          permission_action = Decidim::PermissionAction.new(scope: :admin, action:, subject:)

          new(user, permission_action).permissions.allowed?
        end

        def permissions

          can_manage_partner_organizations?

          permission_action
        end

        private

        def can_manage_partner_organizations?
          return unless permission_action.action == :manage && permission_action.subject == :partner_organizations

          allow! if user.admin?
        end
      end
    end
  end
end
