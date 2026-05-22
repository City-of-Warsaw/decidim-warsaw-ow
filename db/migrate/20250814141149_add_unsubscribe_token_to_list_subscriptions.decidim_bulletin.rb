# frozen_string_literal: true

# This migration comes from decidim_bulletin (originally 20250814000001)
class AddUnsubscribeTokenToListSubscriptions < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_bulletin_list_subscriptions, :unsubscribe_token, :string
    add_index :decidim_bulletin_list_subscriptions, :unsubscribe_token, unique: true

    reversible do |dir|
      dir.up do
        Decidim::Bulletin::ListSubscription.find_each do |subscription|
          subscription.update_column(:unsubscribe_token, SecureRandom.hex(32))
        end
      end
    end

    change_column_null :decidim_bulletin_list_subscriptions, :unsubscribe_token, false
  end
end
