# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class CreateKnowledge < Decidim::Commands::CreateResource
        fetch_form_attributes :title, :organization, :user

        def initialize(form)
          @form = form
        end

        def call
          return broadcast(:invalid) unless @form.valid?
          return broadcast(:invalid, :slug_already_used) if slug_exists?

          max_position = Decidim::Cms::Navigations::KnowledgeItem
                         .where(decidim_knowledge_base_category_id: @form.decidim_knowledge_base_category_id)
                         .maximum(:position) || 0

          if @form.faq.present?
            viewers = @form.faq == "faq_v" ? ["volunteers"] : ["organizers"]
            faq = @form.faq
          else
            faq = nil
            category = Decidim::Cms::Navigations::KnowledgeCategories.find(@form.decidim_knowledge_base_category_id)
            viewers = if Decidim::Cms::Navigations::KnowledgeCategories::GENERAL_CATEGORIES_V.key?(category.general_category.to_sym)
                        ["volunteers"]
                      else
                        ["organizers"]
                      end
          end

          attributes = {
            title: @form.title,
            body: @form.body,
            slug: @form.slug,
            viewers:,
            decidim_user_id: form.current_user.id,
            private: true,
            decidim_organization_id: form.current_organization.id,
            decidim_knowledge_base_category_id: @form.decidim_knowledge_base_category_id,
            visibility_start_date: @form.visibility_start_date,
            visibility_end_date: @form.visibility_end_date,
            faq:,
            meta_title: form.meta_title,
            meta_description: form.meta_description,
            tutorial: @form.tutorial,
            position: max_position + 1
          }

          PaperTrail.request(enabled: false) do
            knowledge_base = Decidim::Cms::Navigations::KnowledgeItem.create!(attributes)
            broadcast(:ok, knowledge_base)
          end
        end

        protected

        def resource_class = Decidim::Cms::Navigations::KnowledgeItem

        private

        def slug_exists?
          Decidim::Cms::Navigations::KnowledgeItem.exists?(
            slug: @form.slug,
            decidim_organization_id: form.current_organization.id
          )
        end
      end
    end
  end
end
