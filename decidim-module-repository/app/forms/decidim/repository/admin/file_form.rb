# frozen_string_literal: true

module Decidim
  module Repository
    module Admin
      class FileForm < Decidim::Form

        include Decidim::TranslatableAttributes

        attribute :title, String
        translatable_attribute :description, String
        translatable_attribute :alt, String
        translatable_attribute :copyright, String

        attribute :file
        attribute :author, String
        attribute :decidim_repository_folder_id, Integer

        validates :title, presence: true
        validates :file, presence: true, unless: ->(form) { form.persisted? }

        mimic :file
      end
    end
  end
end
