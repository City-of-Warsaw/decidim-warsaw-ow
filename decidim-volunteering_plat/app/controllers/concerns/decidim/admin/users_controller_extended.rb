# frozen_string_literal: true

module Decidim
  module Admin
    module UsersControllerExtended
      extend ActiveSupport::Concern
      
      included do
        # Add new action to disable MFA for a user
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
          
          redirect_back(fallback_location: decidim_admin.users_path)
        end
        
        def collection
          @collection ||= current_organization.admins
        end

        def filters_with_values
          {
            blocked_at_null: %w(false true)
          }
        end
      end
    end
  end
end
