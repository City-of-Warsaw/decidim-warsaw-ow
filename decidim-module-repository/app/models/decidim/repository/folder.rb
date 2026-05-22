# frozen_string_literal: true

module Decidim
  module Repository
    class Folder < ApplicationRecord
      self.table_name = "decidim_repository_folders"

      include Decidim::Loggable
      include Decidim::Traceable

      has_many :files,
               class_name: "Decidim::Repository::File",
               foreign_key: "decidim_repository_folder_id"

      belongs_to :organization,
                 class_name: "Decidim::Organization",
                 foreign_key: "decidim_organization_id"

      belongs_to :user,
                 class_name: "Decidim::User",
                 foreign_key: "decidim_user_id"

      scope :alphabetical, ->(dir = :asc) { order(Arel.sql("LOWER(title)") => dir) }

      def self.log_presenter_class_for(_log)
        Decidim::Repository::AdminLog::FolderPresenter
      end
    end
  end
end
