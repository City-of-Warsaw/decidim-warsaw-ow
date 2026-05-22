# frozen_string_literal: true

class AddSubscriptionConfirmationColumns < ActiveRecord::Migration[7.0]
  def up
    add_column :decidim_bulletin_list_subscriptions, :subscribe_token, :string
    add_index :decidim_bulletin_list_subscriptions, :subscribe_token

    add_column :decidim_bulletin_list_subscriptions, :confirmed_at, :datetime

    reversible do |dir|
      dir.up do
        Decidim::Bulletin::ListSubscription.find_each do |subscription|
          subscription.update_column(:subscribe_token, SecureRandom.hex(32))
          subscription.update_column(:confirmed_at, subscription.created_at)
        end
      end
    end
  end

  def down
    remove_index :decidim_bulletin_list_subscriptions, :subscribe_token if index_exists?(:decidim_bulletin_list_subscriptions, :subscribe_token)
    remove_column :decidim_bulletin_list_subscriptions, :subscribe_token

    remove_column :decidim_bulletin_list_subscriptions, :confirmed_at
  end

end
