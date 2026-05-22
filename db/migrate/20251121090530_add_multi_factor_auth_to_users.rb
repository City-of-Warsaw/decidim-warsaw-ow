# frozen_string_literal: true

class AddMultiFactorAuthToUsers < ActiveRecord::Migration[6.1]
  def change
    add_column :decidim_volunteering_user_additional_data, :mfa_enabled, :boolean, default: false, null: false
    add_column :decidim_volunteering_user_additional_data, :mfa_secret_encrypted, :string
    add_column :decidim_volunteering_user_additional_data, :mfa_sent_at, :datetime
    add_column :decidim_volunteering_user_additional_data, :mfa_failed_attempts, :integer, default: 0, null: false
    add_column :decidim_volunteering_user_additional_data, :mfa_locked_until, :datetime
    add_column :decidim_volunteering_user_additional_data, :mfa_promotion_dismissed_at, :datetime
    add_column :decidim_volunteering_user_additional_data, :mfa_remind_later_at, :datetime

    add_index :decidim_volunteering_user_additional_data, :mfa_enabled, name: 'idx_user_additional_data_mfa_enabled'
    add_index :decidim_volunteering_user_additional_data, :mfa_locked_until, name: 'idx_user_additional_data_mfa_locked'
  end
end
