# frozen_string_literal: true

class CreateDecidimVolunteeringMessages < ActiveRecord::Migration[7.0]
  def up
    create_table :decidim_volunteering_messages do |t|
      t.string :title, null: false, limit: 500
      t.text :content, null: false, limit: 5000
      t.string :scope, null: false
      t.integer :scope_id, null: false
      t.jsonb :metadata, default: {}
      t.boolean :allow_reply, default: true, null: false
      t.boolean :send_email_notification, default: true, null: false
      
      t.references :decidim_sender,
                   null: false,
                   foreign_key: { to_table: :decidim_users },
                   index: { name: "idx_volunteering_messages_on_sender_id" }

      t.references :decidim_sender_institution,
                   null: true,
                   foreign_key: { to_table: :decidim_volunteering_institutions },
                   index: { name: "idx_volunteering_messages_on_sender_institution_id" }

      t.references :decidim_organization,
                   null: false,
                   foreign_key: { to_table: :decidim_organizations },
                   index: { name: "idx_volunteering_messages_on_organization_id" }

      t.timestamps
    end

    add_index :decidim_volunteering_messages, :scope, name: "idx_vol_messages_scope"
    add_index :decidim_volunteering_messages, :scope_id, name: "idx_vol_messages_scope_id"
    add_index :decidim_volunteering_messages, [:scope, :scope_id], name: "idx_vol_messages_scope_scope_id"
    add_index :decidim_volunteering_messages, :created_at, name: "idx_vol_messages_created_at"
    add_index :decidim_volunteering_messages, [:decidim_organization_id, :scope], name: "idx_vol_messages_org_scope"
    add_index :decidim_volunteering_messages, [:decidim_organization_id, :scope, :scope_id], name: "idx_vol_messages_org_scope_scope_id"
    add_index :decidim_volunteering_messages, [:decidim_sender_id, :created_at], name: "idx_vol_messages_sender_created"
    add_index :decidim_volunteering_messages, [:decidim_sender_institution_id, :scope], name: "idx_vol_messages_sender_inst_scope"
    add_index :decidim_volunteering_messages, [:decidim_sender_institution_id, :scope, :scope_id], name: "idx_vol_messages_sender_inst_scope_scope_id"
  end

  def down
    drop_table :decidim_volunteering_messages
  end
end
