# frozen_string_literal: true

module Decidim
  module Admin
    module Officializations
      module OfficializationsControllerExtended
        extend ActiveSupport::Concern
        included do
          def collection
            # Fix N+1: Include additional_data to avoid N+1 queries in index view
            @collection ||= current_organization.users.not_deleted.left_outer_joins(:user_moderation)
                                                .where.not(admin: true)
                                                .includes(:additional_data)
          end
          
          # Admin action to disable MFA for a user
          def disable_multi_factor
            user = Decidim::User.find(params[:id])
            
            enforce_permission_to(:update, :user, user: user)
            
            if user.additional_data&.mfa_enabled?
              service = Decidim::Volunteering::MultiFactorAuthService.new(user.additional_data)
              result = service.admin_force_disable(current_user)
              
              if result.success?
                flash[:success] = t("decidim.volunteering.admin.users.disable_multi_factor.success", user_name: user.name)
              else
                flash[:alert] = t("decidim.volunteering.admin.users.disable_multi_factor.error")
              end
            else
              flash[:alert] = t("decidim.volunteering.admin.users.disable_multi_factor.not_enabled")
            end
            
            redirect_to decidim_admin.officializations_path
          end
        end
      end
    end
  end
end
