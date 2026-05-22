class AddDeletedAtToDecidimVolunteeringNews < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_news, :deleted_at, :datetime, index: true
  end
end
