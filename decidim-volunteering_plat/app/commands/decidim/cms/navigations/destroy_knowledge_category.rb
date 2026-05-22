# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class DestroyKnowledgeCategory < Decidim::Commands::DestroyResource
        def initialize(knowledge_category, current_user)
          @knowledge_category = knowledge_category
          @current_user = current_user
        end

        def call
          PaperTrail.request(enabled: false) do
            destroy_knowledge_category!
          end
          broadcast(:ok)
        end

        attr_reader :knowledge_category, :current_user

        private

        def destroy_knowledge_category!
          Decidim.traceability.perform_action!(:delete, knowledge_category, current_user) do
            knowledge_category.destroy!
          end
        end
      end
    end
  end
end
