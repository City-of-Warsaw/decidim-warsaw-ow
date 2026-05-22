# frozen_string_literal: true

module Decidim
  module Volunteering
    module KnowledgeBase
      class Permissions < Decidim::DefaultPermissions
        def permissions
          can_enter_knowledge_item?
          permission_action
        end

        private

        def can_enter_knowledge_item?
          return unless permission_action.action == :enter

          allow! if knowledge_item.nil? || user&.admin? || knowledge_item&.visible_to_public?
        end

        def knowledge_item
          @knowledge_item ||= context.fetch(:knowledge_item)
        end
      end
    end
  end
end
