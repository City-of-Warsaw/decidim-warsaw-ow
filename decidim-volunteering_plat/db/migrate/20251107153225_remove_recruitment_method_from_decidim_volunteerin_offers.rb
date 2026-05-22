class RemoveRecruitmentMethodFromDecidimVolunteerinOffers < ActiveRecord::Migration[7.0]
  def change
    remove_column :decidim_volunteering_offers, :recruitment_method
  end
end
