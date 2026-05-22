# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class RemoveKnowledgeCollection < Command
        def initialize(knowledge_collection, current_user)
          @knowledge_collection = knowledge_collection
          @current_user = current_user
        end

        def call
          return broadcast(:invalid) if @knowledge_collection.empty?

          PaperTrail.request(enabled: false) do
            destroy_knowledge_collection
          end

          broadcast(:ok, @knowledge_collection)
        end

        private

        def destroy_knowledge_collection
          @knowledge_collection.each do |knowledge_item|
            Decidim.traceability.perform_action!(
              :delete,
              knowledge_item,
              current_user
            ) do
              knowledge_item.destroy!
            end
          end
        end
      end
    end
  end
end
