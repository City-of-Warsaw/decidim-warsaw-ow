module Decidim
  class UpdateNotificationSettingsNew < Decidim::Command
    def initialize(form)
      @form = form
    end

    def call
      return broadcast(:invalid) if @form.invalid?

      update_notification_settings

      broadcast(:ok)
    end

    private
    
    def update_notification_settings
      @form.current_user.notification_settings = @form.volunteering_notification_settings
      @form.current_user.save!
    end
  end
end