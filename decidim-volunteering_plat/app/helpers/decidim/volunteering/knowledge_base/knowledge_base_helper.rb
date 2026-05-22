# frozen_string_literal: true

module Decidim
  module Volunteering
    module KnowledgeBase
      module KnowledgeBaseHelper

        def get_knowledge_base_article_path_by_slug(slug)
          article = Cms::Navigations::KnowledgeItem.includes(:knowledge_base_category)
                                                   .find_by(slug:)

          decidim_volunteering_knowledge_base.knowledge_base_organizers_item_path(article.knowledge_base_category.general_category, article.slug) if article.present?
        end

        def schema_json
          Decidim::Volunteering::KnowledgeBase::KnowledgeBaseSchemaOrgService.new(@item).build
        end

        def faq_page?
          params[:general_category] == "faq"
        end
      end
    end
  end
end
