# frozen_string_literal: true

module Decidim
  module Volunteering
    module Messaging
      # Controller for managing user messaging notification settings
      class NotificationSettingsController < Decidim::ApplicationController
        include Decidim::UserProfile
        
        before_action :authenticate_user!

        def show
          @form = NotificationSettingsForm.new(current_user.messaging_notification_settings)
        end

        def update
          @form = NotificationSettingsForm.from_params(params[:notification_settings])
          
          if @form.valid?
            current_user.update_messaging_notification_settings!(@form.attributes)
            
            flash[:notice] = t(".success")
            redirect_to decidim_volunteering_messaging.notification_settings_path
          else
            flash.now[:alert] = t(".error")
            render :show
          end
        end

        private

        def permission_class_chain
          ::Decidim::Volunteering::Permissions
        end
      end
    end
  end
end
