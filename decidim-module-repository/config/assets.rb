# frozen_string_literal: true

base_path = File.expand_path("..", __dir__)

Decidim::Shakapacker.register_path("#{base_path}/app/packs")
Decidim::Shakapacker.register_entrypoints(
  decidim_repository: "#{base_path}/app/packs/entrypoints/decidim_repository.js",
  decidim_repository_admin: "#{base_path}/app/packs/entrypoints/decidim_repository_admin.js",
  decidim_repository_file_admin: "#{base_path}/app/packs/entrypoints/decidim_repository_file_admin.js",
  decidim_repository_image_editor_admin: "#{base_path}/app/packs/entrypoints/decidim_repository_image_editor_admin.js",
  decidim_repository_multiple_files_upload_admin: "#{base_path}/app/packs/entrypoints/decidim_repository_multiple_files_upload_admin.js"
)
Decidim::Shakapacker.register_stylesheet_import("stylesheets/decidim/repository/repository")
