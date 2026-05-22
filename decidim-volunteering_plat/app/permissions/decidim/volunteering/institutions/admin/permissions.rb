# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class Permissions < Decidim::DefaultPermissions
          include Decidim::VolunteeringPlat::UserHelper

          attr_reader :user

          def self.admin_menu_entry_allowed?(user)
            return unless user

            permission_action = Decidim::PermissionAction.new(
              scope: :admin,
              action: :enter,
              subject: :volunteering_institutions
            )

            new(user, permission_action).permissions.allowed?
          end

          def permissions
            return permission_action if permission_action.scope != :admin || permission_action.subject != :volunteering_institutions

            case permission_action.action
            when :read, :enter
              if user.admin?
                allow!
              elsif user.roles.include?("vplat_organizer") && user.respond_to?(:institution) && user.institution.present?
                # Organizer can only access their specific institution, not all institutions
                if institution && user.institution == institution
                  allow!
                end
              end
            when :update
              if user.admin? || (institution && user.roles.include?("vplat_organizer") && user.institution == institution)
                allow!
              end
            when :remove_coordinator
              # admins and coordinators can remove coordinators from their institution
              if user.admin? || (institution && user.roles.include?("vplat_organizer") && user.institution == institution)
                allow!
              end
            when :delete
              # Only admins can delete institutions
              if user.admin?
                allow!
              end
            end

            permission_action
          end

          private

          def institution
            @institution ||= context[:institution]
          end
        end
      end
    end
  end
end
