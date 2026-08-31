# frozen_string_literal: true

module Decidim
  module Volunteering
    module KnowledgeBase
      class KnowledgeBaseItemSearchCardCell < Decidim::ViewModel
        alias knowledge_base_item model

        def show
          render
        end

        def knowledge_base_item_path(knowledge_base_item)
          if organizer_item?
            if knowledge_base_item.faq && knowledge_base_item.faq == "faq_o"
              decidim_volunteering_knowledge_base.knowledge_base_organizers_faq_o_item_path(slug: "najczęściej_zadawane_pytania", anchor: "knowledge-base-article")
            else
              decidim_volunteering_knowledge_base.knowledge_base_organizers_item_path(knowledge_base_item.knowledge_base_category.general_category, knowledge_base_item.slug)
            end
          elsif knowledge_base_item.faq && knowledge_base_item.faq == "faq_v"
            decidim_volunteering_knowledge_base.knowledge_base_volunteers_faq_v_item_path(slug: "najczęściej_zadawane_pytania", anchor: "knowledge-base-article")
          else
            decidim_volunteering_knowledge_base.knowledge_base_volunteers_item_path(knowledge_base_item.knowledge_base_category.general_category, knowledge_base_item.slug)
          end
        end

        def organizer_item?
          class_name.to_sym == :KnowledgeBaseOrganizers
        end

        def volunteer_item?
          class_name.to_sym == :KnowledgeBaseVolunteers
        end
      end
    end
  end
end
