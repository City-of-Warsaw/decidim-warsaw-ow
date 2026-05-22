# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class DestroyKnowledge < Decidim::Commands::DestroyResource
        def initialize(knowledge, current_user)
          @knowledge = knowledge
          @current_user = current_user
        end

        def call
          PaperTrail.request(enabled: false) do
            destroy_knowledge!
          end
          broadcast(:ok)
        end

        attr_reader :knowledge, :current_user

        private

        def destroy_knowledge!
          Decidim.traceability.perform_action!(:delete, knowledge, current_user) do
            knowledge.destroy!
          end
        end
      end
    end
  end
end
