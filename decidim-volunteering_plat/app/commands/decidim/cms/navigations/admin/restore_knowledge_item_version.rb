# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      module Admin
        class RestoreKnowledgeItemVersion < Decidim::Command

          def initialize(current_knowledge_item, version, user)
            @current_knowledge_item = current_knowledge_item
            @version = version
            @user = user
          end

          def call
            PaperTrail.request(enabled: false) do

              return broadcast(:invalid) unless @version.item_id == @current_knowledge_item.id

              Decidim.traceability.perform_action!(:restore_version, @current_knowledge_item, @version, @user) do
                transaction do
                  restore_knowledge_item_version
                  remove_knowledge_item_version
                end
              end
            end
            broadcast(:ok)
          end

          private

          def restore_knowledge_item_version
            @current_knowledge_item.attributes = @current_knowledge_item.attributes.merge(knowledge_item_attributes)
            @current_knowledge_item.save!
          end

          def remove_knowledge_item_version
            @version.destroy!
          end

          def knowledge_item_attributes
            {
              title: previous_knowledge_item.title,
              body: previous_knowledge_item.body,
              slug: previous_knowledge_item.slug,
              viewers: previous_knowledge_item.viewers,
              private: previous_knowledge_item.private,
              position: previous_knowledge_item.position,
              visibility_start_date: previous_knowledge_item.visibility_start_date,
              visibility_end_date: previous_knowledge_item.visibility_end_date,
              meta_title: previous_knowledge_item.meta_title,
              meta_description: previous_knowledge_item.meta_description
            }
          end

          def previous_knowledge_item
            @previous_knowledge_item ||= @version.reify
          end
        end
      end
    end
  end
end
