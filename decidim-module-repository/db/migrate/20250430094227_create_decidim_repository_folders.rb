class CreateDecidimRepositoryFolders < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_repository_folders do |t|
      t.string :title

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
