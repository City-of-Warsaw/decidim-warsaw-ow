# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class Permissions < Decidim::DefaultPermissions
        def permissions
          return Decidim::Volunteering::Events::Admin::Permissions.new(user, permission_action, context).permissions if permission_action.scope == :admin
          return permission_action if permission_action.subject != :event

          case permission_action.action
          when :enter_user_events
            toggle_allow(user.present?)
          end

          can_read_event?
          can_register?
          can_withdraw_event?

          permission_action
        end

        def can_withdraw_event?
          return unless permission_action.action == :withdraw && permission_action.subject == :event

          toggle_allow(user && application&.user == user)
        end

        def can_register?
          return unless [:enter_registration, :register].include?(permission_action.action)

          return disallow! unless user&.volunteer? || user&.organizer?

          return allow! if user.organizer? && event.organizer_event?

          toggle_allow(user.additional_data.age.present? && user.additional_data.age >= event.age) if event.volunteer_event?
        end

        def can_read_event?
          return unless permission_action.action == :read

          return disallow! unless event.visible? || user&.admin? || user&.partner? || event.applications.exists?(user:)

          allow!
        end

        def application
          @application ||= context[:application]
        end

        def event
          @event ||= context.fetch(:event)
        end
      end
    end
  end
end
