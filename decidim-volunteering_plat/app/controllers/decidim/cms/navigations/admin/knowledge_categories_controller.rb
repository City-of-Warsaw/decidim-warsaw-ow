# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      module Admin
        class KnowledgeCategoriesController < ApplicationController
          include Decidim::TranslatableAttributes

          layout "decidim/admin/knowledge"

          helper_method :knowledge_categories_options, :general_categories_o_options, :general_categories_v_options, :category

          def new
            @form = form(Decidim::Cms::Navigations::KnowledgeBaseCategoriesForm).instance
            @form.general_category = params[:general_category] if params[:general_category].present?
            render "decidim/cms/navigations/admin/knowledge/knowledge_categories/new"
          end

          def edit
            @form = form(Decidim::Cms::Navigations::KnowledgeBaseCategoriesForm).from_model(category)
            render "decidim/cms/navigations/admin/knowledge/knowledge_categories/edit"
          end

          def destroy
            Decidim::Cms::Navigations::DestroyKnowledgeCategory.call(category, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("knowledge.knowledge_categories.destroy.success", scope: "decidim.cms.navigations.admin")
                redirect_to knowledge_index_path
              end
              on(:has_items) do
                flash[:notice] = I18n.t("knowledge.knowledge_categories.destroy.error", scope: "decidim.cms.navigations.admin")
                redirect_to knowledge_index_path
              end
            end
          end

          def create
            @form = form(Decidim::Cms::Navigations::KnowledgeBaseCategoriesForm).from_params(params)

            Decidim::Cms::Navigations::CreateKnowledgeCategory.call(@form) do
              on(:ok) do
                flash[:notice] = I18n.t("knowledge.knowledge_categories.create.success", scope: "decidim.cms.navigations.admin")
                redirect_to knowledge_index_path
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("knowledge.knowledge_categories.create.error", scope: "decidim.cms.navigations.admin")
                redirect_to new_knowledge_category_path
              end
            end
          end

          def update
            @form = form(Decidim::Cms::Navigations::KnowledgeBaseCategoriesForm).from_params(params)

            Decidim::Cms::Navigations::UpdateKnowledgeCategories.call(@form, category) do
              on(:ok) do
                flash[:notice] = I18n.t("knowledge.update.success", scope: "decidim.cms.navigations.admin")
                redirect_to knowledge_index_path
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("knowledge.update.error", scope: "decidim.cms.navigations.admin")
                redirect_to knowledge_index_path
              end
            end
          end

          def move_up
            category = Decidim::Cms::Navigations::KnowledgeCategories.find(params[:id])
            swap_with = Decidim::Cms::Navigations::KnowledgeCategories
                        .where(general_category: category.general_category)
                        .where("position < ?", category.position)
                        .order(position: :desc)
                        .first

            if swap_with
              category.position, swap_with.position = swap_with.position, category.position
              category.save!
              swap_with.save!
            end

            redirect_back fallback_location: knowledge_categories_path
          end

          def move_down
            category = Decidim::Cms::Navigations::KnowledgeCategories.find(params[:id])
            swap_with = Decidim::Cms::Navigations::KnowledgeCategories
                        .where(general_category: category.general_category)
                        .where("position > ?", category.position)
                        .order(position: :asc)
                        .first

            if swap_with
              category.position, swap_with.position = swap_with.position, category.position
              category.save!
              swap_with.save!
            end

            redirect_back fallback_location: knowledge_categories_path
          end

          def general_categories_o_options
            Decidim::Cms::Navigations::KnowledgeCategories::GENERAL_CATEGORIES_O.keys.map do |cat|
              [
                I18n.t("categories.organizers.#{cat}", scope: "decidim.cms.navigations.admin.knowledge"),
                cat
              ]
            end
          end

          def general_categories_v_options
            Decidim::Cms::Navigations::KnowledgeCategories::GENERAL_CATEGORIES_V.keys.map do |cat|
              [
                I18n.t("categories.volunteers.#{cat}", scope: "decidim.cms.navigations.admin.knowledge"),
                cat
              ]
            end
          end

          def knowledge_categories_options
            Decidim::Cms::Navigations::KnowledgeCategories.all
          end

          def category
            @category ||= knowledge_categories_options.find(params[:id])
          end
        end
      end
    end
  end
end
