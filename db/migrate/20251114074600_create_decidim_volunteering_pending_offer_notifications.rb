# frozen_string_literal: true

class CreateDecidimVolunteeringPendingOfferNotifications < ActiveRecord::Migration[6.1]
  def change
    create_table :decidim_volunteering_pending_offer_notifications do |t|
      t.references :decidim_volunteering_offer,
                   null: false,
                   index: { name: "index_pending_notifications_on_offer_id" }
      t.references :decidim_volunteering_offer_subscription,
                   null: false,
                   index: { name: "index_pending_notifications_on_subscription_id" }

      t.datetime :created_at, null: false
    end

    add_index :decidim_volunteering_pending_offer_notifications,
              [:decidim_volunteering_offer_id, :decidim_volunteering_offer_subscription_id],
              unique: true,
              name: "index_pending_notifications_uniqueness"
  end
end
