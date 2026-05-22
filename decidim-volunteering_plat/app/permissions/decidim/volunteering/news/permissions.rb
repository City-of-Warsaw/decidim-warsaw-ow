# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      class Permissions < Decidim::DefaultPermissions

        def permissions

          return Decidim::Volunteering::News::Admin::Permissions.new(user, permission_action, context).permissions if permission_action.scope == :admin

          if read_admin_dashboard_action?
            user_can_read_admin_dashboard?
            return permission_action
          end

          can_enter_news?

          permission_action
        end

        private

        def can_enter_news?
          return unless permission_action.action == :enter && permission_action.subject == :news

          return disallow! unless news

          return allow! if user&.admin?

          return disallow! if news.visibility_start_date&.future? || news.visibility_end_date&.past?

          toggle_allow(news.published? && news.status_active?)
        end

        def read_admin_dashboard_action?
          permission_action.action == :read &&
            permission_action.subject == :admin_dashboard
        end

        def user_can_read_admin_dashboard?
          allow! if user.admin?
        end

        def news
          @news ||= context.fetch(:news)
        end
      end
    end
  end
end
