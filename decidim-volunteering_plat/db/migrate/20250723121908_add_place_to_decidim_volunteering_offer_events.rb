# frozen_string_literal: true

class AddPlaceToDecidimVolunteeringOfferEvents < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offer_events, :place, :string
  end
end
