# frozen_string_literal: true

module Decidim
  module Repository
    module Admin
      class UpdateFile < Decidim::Commands::UpdateResource
        fetch_form_attributes :title, :description, :alt, :author, :copyright, :decidim_repository_folder_id, :file
      end
    end
  end
end
