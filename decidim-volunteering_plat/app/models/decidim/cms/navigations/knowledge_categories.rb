# app/models/decidim/knowledge_base_category.rb
module Decidim
  module Cms
    module Navigations
      class KnowledgeCategories < ApplicationRecord
        self.table_name = "decidim_knowledge_base_categories"

        include Decidim::TranslatableResource
        include Decidim::TranslationsHelper

        translatable_fields :title

        validates :title, :general_category, presence: true

        GENERAL_CATEGORIES_O = { legal: :legal, organization: :organization, school: :school, workers: :workers, promotion_o: :promotion_o }.freeze
        GENERAL_CATEGORIES_V = { rights_and_obligations: :rights_and_obligations, psychological_support: :psychological_support, tutorial: :tutorial, promotion_v: :promotion_v, inspirations: :inspirations }.freeze

        has_many :knowledge_base,
                 foreign_key: "decidim_knowledge_base_category_id",
                 class_name: "Decidim::Cms::Navigations::KnowledgeItem",
                 dependent: :destroy

        default_scope { order(:position) }
      end
    end
  end
end