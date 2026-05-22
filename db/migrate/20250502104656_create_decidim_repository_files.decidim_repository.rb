# This migration comes from decidim_repository (originally 20250430100638)
class CreateDecidimRepositoryFiles < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_repository_files do |t|
      t.jsonb :title
      t.jsonb :alt
      t.jsonb :description
      t.string :author
      t.jsonb :copyright

      t.references :decidim_repository_folder,
                   foreign_key: true,
                   index: true

      t.references :decidim_user,
                   null: false,
                   foreign_key: true,
                   index: true

      t.references :decidim_organization,
                   null: false,
                   foreign_key: true,
                   index: true

      t.timestamps
    end
  end
end
