# This migration comes from decidim_volunteering_plat (originally 20261203140000)
# frozen_string_literal: true

class CreateDecidimVolunteeringProfileNameBlindIndexes < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_profile_name_blind_indexes do |t|
      t.references :decidim_volunteering_user_additional_data,
                   null: false,
                   index: false,
                   foreign_key: { to_table: :decidim_volunteering_user_additional_data, on_delete: :cascade }
      t.string :attribute_name, null: false
      t.string :trigram_digest, null: false, limit: 64
      t.index [:decidim_volunteering_user_additional_data_id, :attribute_name, :trigram_digest],
              unique: true,
              name: "idx_profile_name_blind_indexes_on_profile_attribute_digest"
      t.index [:attribute_name, :trigram_digest],
              name: "idx_profile_name_blind_indexes_on_attribute_digest"
    end
  end
end
