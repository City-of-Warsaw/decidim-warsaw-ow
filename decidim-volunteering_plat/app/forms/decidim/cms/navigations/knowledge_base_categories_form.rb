# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class KnowledgeBaseCategoriesForm < Form
        include TranslatableAttributes
        include TranslationsHelper

        alias user current_user

        attribute :id, Integer
        translatable_attribute :title, String
        attribute :general_category, String

        validates :title, translatable_presence: true
      end
    end
  end
end
