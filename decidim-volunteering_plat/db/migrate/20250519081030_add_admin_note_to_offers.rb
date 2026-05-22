class AddAdminNoteToOffers < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offers, :admin_note, :text
  end
end
