# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class CreateKnowledgeCategory < Decidim::Commands::CreateResource
        def initialize(form)
          @form = form
        end

        def call
          return broadcast(:invalid) unless @form.valid?
          max_position = Decidim::Cms::Navigations::KnowledgeCategories
                           .where(general_category: @form.general_category)
                           .maximum(:position) || 0
          knowledge_base_category = Decidim::Cms::Navigations::KnowledgeCategories.create!(
            title: @form.title,
            general_category: @form.general_category,
            position: max_position + 1,
          )
          broadcast(:ok, knowledge_base_category)
        end

        protected

        def resource_class = Decidim::Cms::Navigations::KnowledgeCategories
      end
    end
  end
end
