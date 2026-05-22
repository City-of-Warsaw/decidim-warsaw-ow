# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      class UpdateKnowledge < Command
        include ::Decidim::AttachmentAttributesMethods

        attr_reader :form

        def initialize(form, knowledge_resource)
          @form = form
          @knowledge = knowledge_resource
        end

        # this runs the command
        def call
          return broadcast(:invalid) unless @form.valid?

          update_knowledge_base

          if @knowledge.save
            broadcast(:ok, @knowledge)
          else
            broadcast(:invalid)
          end
        end

        private

        def update_knowledge_base
          @knowledge.assign_attributes(attributes)
        end

        def attributes
          @viewers = @knowledge.viewers
          if form.decidim_knowledge_base_category_id.present?
            @category = Decidim::Cms::Navigations::KnowledgeCategories.find(form.decidim_knowledge_base_category_id)
            @general_category = @category.general_category
            @viewers = if Decidim::Cms::Navigations::KnowledgeCategories::GENERAL_CATEGORIES_O.key?(@general_category.to_sym)
                         ["organizers"]
                       else
                         ["volunteers"]
                        end
          end
          {
            title: form.title,
            body: form.body,
            slug: form.slug,
            visibility_start_date: form.visibility_start_date,
            visibility_end_date: form.visibility_end_date,
            meta_title: form.meta_title,
            meta_description: form.meta_description,
            decidim_knowledge_base_category_id: form.decidim_knowledge_base_category_id,
            viewers: @viewers,
            tutorial: form.tutorial,
            updated_at: Time.current
          }
        end
      end
    end
  end
end
