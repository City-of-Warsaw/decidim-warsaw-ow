class AddGivenConsentsColumnToDecidimVolunteeringOfferSubscribers < ActiveRecord::Migration[7.0]
  def change

    add_column :decidim_volunteering_offer_subscribers, :given_consents, :jsonb, null: false, default: {}
  end
end
