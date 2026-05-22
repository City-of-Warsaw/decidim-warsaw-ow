class AddAdditionalDataToVersions < ActiveRecord::Migration[7.0]
  def change
    add_column :versions, :additional_data, :jsonb, default: {}, null: false
  end
end
