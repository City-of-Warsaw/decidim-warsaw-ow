# frozen_string_literal: true

class UpdateDefaultUserNotificationSettings < ActiveRecord::Migration[6.1]
  class DecidimUser < ApplicationRecord
    self.table_name = :decidim_users
  end

  def up
    # Setting default notification settings for users
    DecidimUser.where(notifications_sending_frequency: 'daily')
               .update_all(notifications_sending_frequency: 'real_time')

    # Enabling all direct message types for users
    DecidimUser.where(direct_message_types: 'all')
               .update_all(direct_message_types: 'none')
  end

  def down
    # Restoring previous default notification settings
    DecidimUser.where(notifications_sending_frequency: 'real_time')
               .update_all(notifications_sending_frequency: 'daily')

    DecidimUser.where(direct_message_types: 'none')
               .update_all(direct_message_types: 'all')
  end
end
