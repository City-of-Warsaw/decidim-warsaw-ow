# frozen_string_literal: true

module Decidim
  module Volunteering
    module KnowledgeBase
      class KnowledgeBaseController < ApplicationController

        helper Decidim::Volunteering::KnowledgeBase::KnowledgeBaseHelper

        before_action :set_context

        helper_method :general_categories_o, :general_categories_v, :first_category, :categories_for_general, :items_for_category, :category_for_item

        def index
          @context = params[:context]
          @title = if @context == "volunteers"
                     t("knowledge_base_title_volunteers")
                   else
                     t("knowledge_base_title_organizers")
                   end
        end

        def show
          @slug = params[:slug]
          @context = params[:context]
          @general_category = params[:general_category]
          @item = nil
          @item = if @general_category == "faq"
                    item = if @context == "volunteers"
                             Decidim::Cms::Navigations::KnowledgeItem.find_by(faq: "faq_v")
                           else
                             Decidim::Cms::Navigations::KnowledgeItem.find_by(faq: "faq_o")
                           end
                    item&.visible_to_public? ? item : nil
                  else
                    Decidim::Cms::Navigations::KnowledgeItem.find_by(slug: @slug, status: "active")
                  end
          @title = if @context == "volunteers"
                     t("knowledge_base_title_volunteers")
                   else
                     t("knowledge_base_title_organizers")
                   end
          enforce_permission_to(:enter, :knowledge_item, knowledge_item: @item)
        end

        private

        def general_categories_o
          Decidim::Cms::Navigations::KnowledgeCategories::GENERAL_CATEGORIES_O.keys.map do |cat|
            [
              I18n.t("categories.organizers.#{cat}", scope: "decidim.cms.navigations.admin.knowledge"),
              cat
            ]
          end
        end

        def general_categories_v
          Decidim::Cms::Navigations::KnowledgeCategories::GENERAL_CATEGORIES_V.keys.map do |cat|
            [
              I18n.t("categories.volunteers.#{cat}", scope: "decidim.cms.navigations.admin.knowledge"),
              cat
            ]
          end
        end

        def items_for_category(category)
          return [] unless @context

          query = Decidim::Cms::Navigations::KnowledgeItem
                  .where(decidim_knowledge_base_category_id: category.id)
                  .where("viewers @> ARRAY[?]::varchar[]", [@context])
                  .order(:position)

          if current_user&.admin
            query.select do |item|
              item.visible_to_admin?
            end
          else
            query.select do |item|
              item.visible_to_public?
            end
          end
        end

        def categories_for_general(general_category)
          Decidim::Cms::Navigations::KnowledgeCategories
            .where(general_category:)
            .order(:position)
        end

        def first_category(general_category)
          Decidim::Cms::Navigations::KnowledgeCategories
            .where(general_category:)
            .order(:position)
            .first
        end

        # def first_knowledge_base_item(general_category)
        #   Decidim::Cms::Navigations::KnowledgeCategories
        #     .where(general_category: general_category)
        #     .order(:position)
        #     .each do |category|
        #     item = Decidim::Cms::Navigations::KnowledgeItem
        #              .where(decidim_knowledge_base_category_id: category.id)
        #              .where(private: false)
        #              .order(:position)
        #              .first
        #
        #     return item.slug if item
        #   end
        #
        #   'empty'
        # end

        def category_for_item(slug)
          @item = Decidim::Cms::Navigations::KnowledgeItem.find_by(slug:)
          @item&.decidim_knowledge_base_category_id || ""
        end

        def set_context
          @context = params[:context]
          redirect_to knowledge_base_index_path, alert: "Invalid section" unless %w(volunteers organizers).include?(@context)
        end
      end
    end
  end
end
