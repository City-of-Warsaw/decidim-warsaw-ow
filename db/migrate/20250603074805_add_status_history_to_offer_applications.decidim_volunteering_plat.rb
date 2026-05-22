# This migration comes from decidim_volunteering_plat (originally 20250603074556)
class AddStatusHistoryToOfferApplications < ActiveRecord::Migration[7.0]
  def change
    add_column :decidim_volunteering_offer_applications, :status_history, :jsonb, default: [], null: false

    reversible do |dir|
      dir.up do
        # Initialize status_history for existing records with their current status
        execute <<-SQL
          UPDATE decidim_volunteering_offer_applications
          SET status_history = jsonb_build_array(
            jsonb_build_object(
              'status', application_status,
              'changed_at', created_at
            )
          )
          WHERE status_history = '[]'::jsonb;
        SQL
      end
    end
  end
end
