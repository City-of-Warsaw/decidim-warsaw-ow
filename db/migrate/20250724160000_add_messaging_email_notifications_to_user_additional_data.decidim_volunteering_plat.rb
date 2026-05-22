# frozen_string_literal: true

class AddMessagingEmailNotificationsToUserAdditionalData < ActiveRecord::Migration[7.0]
  def up
    add_column :decidim_volunteering_user_additional_data, 
               :messaging_email_notifications_enabled, 
               :boolean, 
               default: true, 
               null: false
  end

  def down
    remove_column :decidim_volunteering_user_additional_data, :messaging_email_notifications_enabled
  end
end
