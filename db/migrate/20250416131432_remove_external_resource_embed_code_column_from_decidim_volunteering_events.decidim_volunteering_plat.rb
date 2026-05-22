# This migration comes from decidim_volunteering_plat (originally 20250416130912)
class RemoveExternalResourceEmbedCodeColumnFromDecidimVolunteeringEvents < ActiveRecord::Migration[7.0]
  def change
    remove_column :decidim_volunteering_events, :external_resource_embed_code, :string
  end
end
