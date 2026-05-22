# frozen_string_literal: true

module Decidim
  class UserPartnerPermissions < DefaultPermissions

    def permissions
      if user_partner?
        allow! if read_admin_dashboard_action?
      end

      permission_action
    end

    def read_admin_dashboard_action?
      permission_action.subject == :admin_dashboard &&
        permission_action.action == :read
    end

    private

    def user_partner?
      user && !user.admin? && user.partner?
    end
  end
end
