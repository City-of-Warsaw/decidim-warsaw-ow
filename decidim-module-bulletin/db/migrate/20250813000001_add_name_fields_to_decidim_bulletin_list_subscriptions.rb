# frozen_string_literal: true

class AddNameFieldsToDecidimBulletinListSubscriptions < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_bulletin_list_subscriptions, :first_name, :string
    add_column :decidim_bulletin_list_subscriptions, :last_name, :string
  end
end
