# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class UpdateKnowledgeCategories < Command
        def initialize(form, category)
          @form = form
          @knowledge_category = category
        end

        # this runs the command
        def call
          return broadcast(:invalid) unless @form.valid?

          update_knowledge_category

          if @knowledge_category.save
            broadcast(:ok, @knowledge_category)
          else
            broadcast(:invalid)
          end
        end

        private

        def update_knowledge_category
          @knowledge_category.title = @form.title
        end
      end
    end
  end
end
