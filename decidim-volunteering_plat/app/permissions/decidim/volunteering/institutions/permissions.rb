# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      class Permissions < Decidim::DefaultPermissions

        def permissions
          return Decidim::Volunteering::Institutions::Admin::Permissions.new(user, permission_action, context).permissions if permission_action.scope == :admin

          return permission_action if permission_action.subject != :institution

          if user&.admin?
            allow!
            return permission_action
          end

          can_enter_institution?

          permission_action
        end

        private

        def can_enter_institution?
          return unless permission_action.action == :enter

          allow! if institution.main_institution.verified?
        end

        def institution
          @institution ||= context[:institution]
        end
      end
    end
  end
end
