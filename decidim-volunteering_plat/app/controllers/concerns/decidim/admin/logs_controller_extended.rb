# frozen_string_literal: true

module Decidim
  module Admin
    module LogsControllerExtended
      extend ActiveSupport::Concern
      included do

        helper_method :resource_types, :resource_type_actions, :roles, :users

        def resource_types
          @resource_types ||= Decidim::ActionLog.select(:resource_type)
                                                .distinct
                                                .order(resource_type: :asc)
                                                .pluck(:resource_type)
                                                .map { |resource_type| [I18n.t("resource_types.#{resource_type}", scope: "decidim.admin.logs.filters"), resource_type] }
                                                .sort
        end

        def resource_type_actions
          @resource_type_actions ||= Decidim::ActionLog.select(:action)
                                                       .distinct
                                                       .order(action: :asc)
                                                       .pluck(:action)
                                                       .map { |action| [I18n.t("action_types.#{action}", scope: "decidim.admin.logs.filters"), action] }
                                                       .sort
        end

        def users
          @users ||= Decidim::User.joins(:additional_data)
                                  .select([:id,
                                           :nickname,
                                           :deleted_at,
                                           "decidim_volunteering_user_additional_data.first_name",
                                           "decidim_volunteering_user_additional_data.last_name"
                                          ])
                                  .order("decidim_volunteering_user_additional_data.last_name, decidim_volunteering_user_additional_data.first_name")
                                  .sort { |user| user.deleted_at.present? ? 1 : 0 }
                                  .map { |user| [user_display_name(user), user.id] }
        end

        def base_query
          root_query.preload(:participatory_space, :resource, :component)
                    .includes(:user, :version)
        end

        def user_display_name(user)
          if user.deleted_at.present?
            user_name = I18n.t("decidim.profile.deleted")
          elsif user.first_name.present? && user.last_name.present?
            user_name = user.first_name + " " + user.last_name
          else
            user_name = user.nickname
          end

          user_name + " (ID: #{user.id})"
        end

        def roles
          available_roles = [[I18n.t("decidim.roles.admin"), "admin"]]
          available_roles = available_roles + Decidim::VolunteeringPlat::ROLES.map { |role| [I18n.t("decidim.admin.models.user.fields.roles.#{role}"), role] }
          available_roles.sort
        end
      end
    end
  end
end
