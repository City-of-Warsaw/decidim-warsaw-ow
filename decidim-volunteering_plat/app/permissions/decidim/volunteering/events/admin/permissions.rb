# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        class Permissions < Decidim::DefaultPermissions

          include Decidim::VolunteeringPlat::UserHelper

          attr_reader :user

          def self.admin_menu_entry_allowed?(user)
            return unless user

            permission_action = Decidim::PermissionAction.new(
              scope: :admin,
              action: :enter,
              subject: :volunteering_events
            )

            new(user, permission_action).permissions.allowed?
          end

          def permissions
            return permission_action if permission_action.scope != :admin || permission_action.subject != :volunteering_events

            if user.admin?
              allow!
              return permission_action
            end

            case permission_action.action
            when :enter, :create
              # For event-specific actions, check if user is the author of the event
              # For global actions (when no specific event), allow any partner
              if event.present?
                toggle_allow(user.partner? && author?)
              else
                toggle_allow(user.partner?)
              end
            when :update, :destroy
              toggle_allow(author?)
            end

            permission_action
          end

          def event
            @event ||= context.fetch(:event, nil)
          end

          def author?
            return false unless event && user
            user == event.user
          end
        end
      end
    end
  end
end
