module Decidim
  module Bulletin
    class EmailTemplate < ApplicationRecord
      self.table_name = "decidim_bulletin_email_templates"

      include Decidim::Loggable

      belongs_to :organization, foreign_key: "decidim_organization_id", class_name: "Decidim::Organization"

      def self.log_presenter_class_for(_log)
        Decidim::Bulletin::AdminLog::EmailTemplatePresenter
      end
    end
  end
end
