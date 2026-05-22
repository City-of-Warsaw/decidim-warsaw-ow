# frozen_string_literal: true

class CreateDecidimVolunteeringMessageRecipients < ActiveRecord::Migration[7.0]
  def up
    create_table :decidim_volunteering_message_recipients do |t|
      t.datetime :sent_at, null: false
      t.datetime :read_at, null: true
      
      t.references :decidim_volunteering_message,
                   null: false,
                   foreign_key: true,
                   index: { name: "idx_volunteering_message_recipients_on_message_id" }
      
      t.references :decidim_recipient,
                   null: true,
                   foreign_key: { to_table: :decidim_users },
                   index: { name: "idx_volunteering_message_recipients_on_recipient_id" }

      # Institution ID for institutional messages
      # When present, this recipient record represents a message sent to the institution
      t.references :decidim_institution,
                   null: true,
                   foreign_key: { to_table: :decidim_volunteering_institutions },
                   index: { name: "idx_volunteering_message_recipients_on_institution_id" }

      t.timestamps
    end

    add_index :decidim_volunteering_message_recipients, :sent_at, name: "idx_vol_msg_recipients_sent_at"
    add_index :decidim_volunteering_message_recipients, :read_at, name: "idx_vol_msg_recipients_read_at"
    add_index :decidim_volunteering_message_recipients, [:decidim_recipient_id, :read_at], name: "idx_vol_msg_recipients_user_read"
    add_index :decidim_volunteering_message_recipients, [:decidim_recipient_id, :sent_at], name: "idx_vol_msg_recipients_user_sent"
    add_index :decidim_volunteering_message_recipients, [:decidim_institution_id, :read_at], name: "idx_vol_msg_recipients_inst_read"
    add_index :decidim_volunteering_message_recipients, [:decidim_institution_id, :sent_at], name: "idx_vol_msg_recipients_inst_sent"
    add_index :decidim_volunteering_message_recipients, [:decidim_volunteering_message_id, :decidim_recipient_id], 
              name: "idx_volunteering_message_recipients_user_unique", unique: true
    add_index :decidim_volunteering_message_recipients, [:decidim_volunteering_message_id, :decidim_institution_id], 
              name: "idx_volunteering_message_recipients_institution_unique", unique: true
  end

  def down
    drop_table :decidim_volunteering_message_recipients
  end
end
