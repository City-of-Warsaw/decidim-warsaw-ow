# frozen_string_literal: true

module Decidim
  module Volunteering
    module Knowledge
      module Admin
        class KnowledgeTrashCleanUpJob < ApplicationJob
          queue_as :default

          def perform
            knowledge_list = Decidim::Cms::Navigations::KnowledgeItem.deleted.where("deleted_at < ?", Decidim::Volunteering::KnowledgeBase.knowledge_base_max_days_in_trash.ago)
            knowledge_list.destroy_all
          end
        end
      end
    end
  end
end
