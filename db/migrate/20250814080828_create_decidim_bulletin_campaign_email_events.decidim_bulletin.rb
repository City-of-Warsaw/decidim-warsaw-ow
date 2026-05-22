# frozen_string_literal: true

# This migration comes from decidim_bulletin (originally 20250814000001)
class CreateDecidimBulletinCampaignEmailEvents < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_bulletin_campaign_email_events do |t|
      t.references :campaign, null: false, foreign_key: { to_table: :decidim_bulletin_campaigns }
      t.references :subscription, null: false, foreign_key: { to_table: :decidim_bulletin_list_subscriptions }
      
      t.string :event_type, null: false # sent, opened, clicked
      t.string :link_url # only for clicked events
      
      t.timestamps
    end
    
    add_index :decidim_bulletin_campaign_email_events, [:campaign_id, :subscription_id, :event_type], name: 'idx_bulletin_campaign_events_on_campaign_subscription_type'
  end
end
