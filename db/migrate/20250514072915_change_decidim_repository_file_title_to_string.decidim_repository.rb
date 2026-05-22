# This migration comes from decidim_repository (originally 20250514072755)
class ChangeDecidimRepositoryFileTitleToString < ActiveRecord::Migration[7.0]
  def up
    change_column :decidim_repository_files, :title, :string, null: false
  end

  def down
    change_column :decidim_repository_files, :title, :jsonb, null: false
  end
end
