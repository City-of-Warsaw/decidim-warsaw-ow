# frozen_string_literal: true

# This migration comes from decidim_volunteering_plat
class CreateVolunteeringOfferEvents < ActiveRecord::Migration[7.0]
  def change

    # Table for events within volunteering offers
    create_table :decidim_volunteering_offer_events do |t|
      # Relation to volunteering offer
      t.references :decidim_volunteering_offer, foreign_key: true, null: false, index: { name: 'idx_offer_events_on_offer_id' }

      # Basic information about the event
      t.jsonb :title, null: false
      t.jsonb :description
      t.date :start_date # Event start date (can last up to 3 days) [3.3.41]
      t.date :end_date # Event end date [3.3.41]

      # Sign-up period (visibility for registrations) [3.3.41, 3.3.6, 3.3.43]
      t.timestamp :sign_up_start_date, null: false
      t.timestamp :sign_up_end_date, null: false

      # Event configuration [3.3.41]
      t.boolean :has_blocks, null: false, default: false # Does the event have time blocks?

      # Configuration for events with blocks [3.3.42]
      t.boolean :allow_multiple_block_registrations # Can register for multiple blocks (if has_blocks is TRUE)?

      # Volunteer application status filtering
      t.text :allowed_application_statuses, array: true, default: [] # Array of allowed application statuses

      # Event status [3.3.42]
      t.string :status # e.g., 'Upcoming', 'Ongoing', 'Finished'

      t.timestamps # created_at, updated_at
    end


    # Event targeting positions
    create_table :decidim_volunteering_offer_event_positions do |t|
      t.references :decidim_volunteering_offer_event, foreign_key: true, null: false, index: { name: 'idx_offer_event_positions_on_event_id' }
      t.references :decidim_volunteering_offer_position, foreign_key: true, null: false, index: { name: 'idx_offer_event_positions_on_position_id' }
      t.timestamps

      # Prevent duplicate targeting
      t.index [:decidim_volunteering_offer_event_id, :decidim_volunteering_offer_position_id],
              unique: true,
              name: 'idx_offer_event_positions_unique'
    end

    # Event targeting tags
    create_table :decidim_volunteering_offer_event_tags do |t|
      t.references :decidim_volunteering_offer_event, foreign_key: true, null: false, index: { name: 'idx_offer_tags_on_event_id' }
      t.references :decidim_volunteering_offer_tag, foreign_key: true, null: false, index: { name: 'idx_offer_tags_on_tag_id' }
      t.timestamps

      # Prevent duplicate targeting
      t.index [:decidim_volunteering_offer_event_id, :decidim_volunteering_offer_tag_id],
              unique: true,
              name: 'idx_offer_tags_unique'
    end


    # Table for time blocks within events
    create_table :decidim_volunteering_offer_event_blocks do |t|
      # Relation to the event the block belongs to
      t.references :decidim_volunteering_offer_event, foreign_key: true, null: false, index: { name: 'idx_offer_event_blocks_on_offer_event_id' }

      # Block information [3.3.42]
      t.jsonb :title, null: false
      t.timestamp :start_at, null: false # Block start date and time [3.3.42] - changed from start_time
      t.timestamp :end_at, null: false # Block end date and time [3.3.42] - changed from end_time
      t.integer :capacity, null: false # Block capacity limit [3.3.42]

      # Virtual block indicator - true for automatically created blocks
      t.boolean :virtual_block, null: false, default: false

      t.timestamps # created_at, updated_at
    end

    # Table for volunteer registrations for EVENT BLOCKS (unified approach for events with and without blocks)
    create_table :decidim_volunteering_offer_event_block_registrations do |t|
      # Relation to the event block
      t.references :decidim_volunteering_offer_event_block, foreign_key: true, null: false, index: { name: 'idx_offer_event_block_registrations_on_block_id' }

      # Relation to the offer application (volunteer)
      t.references :decidim_volunteering_offer_application, foreign_key: true, null: false, index: { name: 'idx_offer_event_block_registrations_on_application_id' }

      # Registration and withdrawal time [3.1.5, 3.3.5]
      t.timestamp :registered_at, null: false
      t.timestamp :withdrawal_at # Can be NULL if no withdrawal

      t.timestamps # created_at, updated_at

      # Prevent multiple registrations of the same application for the same block
      t.index [:decidim_volunteering_offer_application_id, :decidim_volunteering_offer_event_block_id], unique: true, name: 'idx_offer_event_block_registrations_application_block_unique'
    end
  end
end


