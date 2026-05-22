# This migration comes from decidim_volunteering_plat (originally 20251107153225)
class RemoveRecruitmentMethodFromDecidimVolunteerinOffers < ActiveRecord::Migration[7.0]
  def change
    remove_column :decidim_volunteering_offers, :recruitment_method
  end
end
