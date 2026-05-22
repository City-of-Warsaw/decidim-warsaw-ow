# This migration comes from decidim_volunteering_plat (originally 20250213123734)
class CreateDecidimVolunteeringEventSponsorships < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_volunteering_event_sponsorships do |t|
      t.jsonb :title
      t.belongs_to :decidim_volunteering_event,
                   class_name: "Decidim::Volunteering::Event",
                   foreign_key: "decidim_volunteering_event_id",
                   index: {
                     name: "idx_decidim_event_sponsorship_on_decidim_volunteering_event"
                   }

      t.timestamps
    end
  end
end
