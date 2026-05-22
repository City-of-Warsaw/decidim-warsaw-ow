# This migration comes from decidim_volunteering_plat (originally 20250310122902)
class ChangeDecidimVolunteeringOffersVolunteerAgeColumn < ActiveRecord::Migration[7.0]
  def up
    add_column :decidim_volunteering_offers, :volunteer_age_integer, :integer, default: 0

    Decidim::Volunteering::Offer.reset_column_information
    Decidim::Volunteering::Offer.find_each do |offer|
      offer.update_columns(volunteer_age_integer: Decidim::Volunteering::Offer::VOLUNTEER_AGE[offer.volunteer_age.to_sym])
    end

    remove_column :decidim_volunteering_offers, :volunteer_age, :string

    rename_column :decidim_volunteering_offers, :volunteer_age_integer, :volunteer_age
  end

  def down
    add_column :decidim_volunteering_offers, :volunteer_age_string, :string

    Decidim::Volunteering::Offer.reset_column_information
    Decidim::Volunteering::Offer.find_each do |offer|
      offer.update_columns(volunteer_age_string: Decidim::Volunteering::Offer::VOLUNTEER_AGE.key(offer.volunteer_age))
    end

    remove_column :decidim_volunteering_offers, :volunteer_age, :integer

    rename_column :decidim_volunteering_offers, :volunteer_age_string, :volunteer_age
  end
end
