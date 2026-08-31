# This migration comes from decidim_volunteering_plat (originally 20260609135743)
class DisableNotNullOnDecidimVolunteeringOfferWorkCardsDecidimUserId < ActiveRecord::Migration[7.0]
  def change
    change_column_null :decidim_volunteering_work_cards, :decidim_user_id, true
  end
end
