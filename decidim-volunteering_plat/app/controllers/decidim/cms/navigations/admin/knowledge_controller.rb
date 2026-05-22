# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      module Admin
        class KnowledgeController < ApplicationController
          include Decidim::TranslatableAttributes
          include Decidim::VolunteeringPlat::TrashableResources
          include Decidim::Admin::Filterable

          add_breadcrumb_item_from_menu :admin_knowledge_base_menu

          helper_method :knowledge_list, :knowledge_resource, :blank_knowledge_item, :categories_options, :categories_list, :general_categories_list_o, :general_categories_list_v,
                        :faq_v_knowledge_item, :faq_o_knowledge_item, :archived_knowledge_list, :faq_value, :organizer_category_ids

          layout "decidim/admin/knowledge"

          def index
            enforce_permission_to(:read, :knowledge)
          end

          def archived
            enforce_permission_to(:read, :knowledge)
          end

          def new
            enforce_permission_to(:create, :knowledge)
            @faq = params[:faq]

            # Check if we have copy data in session
            if session[:copy_data].present?
              news = Decidim::Volunteering::News::News.find(session.dig(:copy_data, :id))
              params = {
                title: news.title,
                body: news.body,
                viewers: ["organizers"],
                private: false,
                slug: news.slug,
                visibility_start_date: news.visibility_start_date,
                visibility_end_date: news.visibility_end_date
              }
              @form = form(Decidim::Cms::Navigations::KnowledgeBaseForm).from_params(params)

              # Clear session data after using it
              session.delete(:copy_data)
            else
              @form = form(Decidim::Cms::Navigations::KnowledgeBaseForm).instance
            end
          end

          def create
            enforce_permission_to(:create, :knowledge)

            @form = form(Decidim::Cms::Navigations::KnowledgeBaseForm).from_params(params)

            Decidim::Cms::Navigations::CreateKnowledge.call(@form) do
              on(:ok) do
                flash[:notice] = I18n.t("knowledge.create.success", scope: "decidim.cms.navigations.admin")
                redirect_to knowledge_index_path
              end

              on(:invalid) do |error_type = nil|
                error_key = error_type == :slug_already_used ? "slug_already_used" : "error"
                flash.now[:alert] = I18n.t("knowledge.create.#{error_key}", scope: "decidim.cms.navigations.admin")
                render :new, locals: { faq: @form.faq }
              end
            end
          end

          def destroy
            Decidim::Cms::Navigations::DestroyKnowledge.call(knowledge_resource, current_user) do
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

          def edit
            enforce_permission_to(:manage, :knowledge)
            @faq = params[:faq]
            @form = form(Decidim::Cms::Navigations::KnowledgeBaseForm).from_model(knowledge_resource)
          end

          def update
            enforce_permission_to(:manage, :knowledge)
            @form = form(Decidim::Cms::Navigations::KnowledgeBaseForm).from_params(params)

            Decidim::Cms::Navigations::UpdateKnowledge.call(@form, knowledge_resource) do
              on(:ok) do
                flash[:notice] = I18n.t("knowledge.update.success", scope: "decidim.cms.navigations.admin")
                redirect_to knowledge_index_path
              end

              on(:invalid) do |error_type = nil|
                error_key = error_type == :slug_already_used ? "slug_already_used" : "error"
                flash.now[:alert] = I18n.t("knowledge.update.#{error_key}", scope: "decidim.cms.navigations.admin")
                render :edit, locals: { faq: @faq }
              end
            end
          end

          def archive
            enforce_permission_to(:manage, :knowledge)
            item = Decidim::Cms::Navigations::KnowledgeItem.find(params[:id])
            if item.status == "active"
              item.update!(status: "archived")
              redirect_back fallback_location: knowledge_index_path
            else
              item.update!(status: "active")
              redirect_back fallback_location: archived_knowledge_index_path
            end
          end

          def toggle_privacy
            item = Decidim::Cms::Navigations::KnowledgeItem.find(params[:id])
            item.update!(private: !item.private)
            redirect_back fallback_location: knowledge_index_path
          end

          def move_up
            item = Decidim::Cms::Navigations::KnowledgeItem.find(params[:id])
            swap_position(item, :up)
            redirect_back fallback_location: knowledge_index_path
          end

          def move_down
            item = Decidim::Cms::Navigations::KnowledgeItem.find(params[:id])
            swap_position(item, :down)
            redirect_back fallback_location: knowledge_index_path
          end

          def clone
            enforce_permission_to(:create, :knowledge)
            original = Decidim::Cms::Navigations::KnowledgeItem.find(params[:id])
            attributes = original.attributes.except("id", "created_at", "updated_at")
            @form = form(Decidim::Cms::Navigations::KnowledgeBaseForm).from_params(attributes)
            render :new
          end

          def copy_to_news
            enforce_permission_to(:create, :news)

            # Store copy data in session
            session[:copy_data] = { id: knowledge_resource.id }

            redirect_to decidim_admin_volunteering_news.new_news_path
          end

          def bulk_delete
            enforce_permission_to(:destroy, :knowledge_item)

            @knowledge_list = Decidim::Cms::Navigations::KnowledgeItem.where(id: params[:knowledge_ids])

            RemoveKnowledgeCollection.call(@knowledge_list, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("knowledge.bulk_destroy.success", scope: "decidim.cms.navigations.admin")
                redirect_to manage_trash_knowledge_index_path
              end

              on(:invalid) do
                flash[:alert] = I18n.t("knowledge.bulk_destroy.error", scope: "decidim.cms.navigations.admin")
                redirect_back(fallback_location: manage_trash_knowledge_index_path)
              end
            end
          end

          private

          def swap_position(item, direction)
            siblings = Decidim::Cms::Navigations::KnowledgeItem.where(decidim_knowledge_base_category_id: item.decidim_knowledge_base_category_id).order(:position)

            index = siblings.index(item)
            return if index.nil?

            swap_with_index = direction == :up ? index - 1 : index + 1
            swap_with = siblings[swap_with_index]
            return if swap_with.nil?

            item_position = item.position
            item.update!(position: swap_with.position)
            swap_with.update!(position: item_position)
          end

          def blank_knowledge_item
            @blank_knowledge_item ||= Decidim::Cms::Navigations::KnowledgeBaseForm.new
          end

          def deleted_knowledge_list
            @knowledge_list = Decidim::Cms::Navigations::KnowledgeItem.where(organization: current_organization)
                                                                      .where(status: :deleted)
                                                                      .order(id: :asc)
          end

          def archived_knowledge_list
            @archived_knowledge_list = Decidim::Cms::Navigations::KnowledgeItem.where(organization: current_organization)
                                                                               .where(status: :archived)
                                                                               .order(id: :asc)
          end

          def knowledge_list
            @knowledge_list = Decidim::Cms::Navigations::KnowledgeItem.where(organization: current_organization)
                                                                      .where(status: :active)
                                                                      .order(id: :asc)
          end

          def knowledge_resource
            return Decidim::Cms::Navigations::KnowledgeItem.new unless params[:id]

            @knowledge_resource ||= collection.find(params[:id])
          end

          def general_categories_list_o
            Decidim::Cms::Navigations::KnowledgeCategories::GENERAL_CATEGORIES_O
          end

          def general_categories_list_v
            Decidim::Cms::Navigations::KnowledgeCategories::GENERAL_CATEGORIES_V
          end

          def categories_list
            Decidim::Cms::Navigations::KnowledgeCategories.all
          end

          def faq_v_knowledge_item
            @faq_v_knowledge_item ||= Decidim::Cms::Navigations::KnowledgeItem.find_by(faq: "faq_v")
          end

          def faq_o_knowledge_item
            @faq_o_knowledge_item ||= Decidim::Cms::Navigations::KnowledgeItem.find_by(faq: "faq_o")
          end

          def trashable_deleted_resource_type
            :knowledge_item
          end

          def trashable_deleted_resource
            return Decidim::Cms::Navigations::KnowledgeItem.new unless params[:id]

            @knowledge_list ||= collection.where(slug: params[:id]).or(collection.where(id: params[:id])).first
          end

          def trashable_deleted_resources
            @trashable_deleted_resources ||= Decidim::Cms::Navigations::KnowledgeItem.where(id: params[:news_ids])
          end

          def trashable_deleted_collection
            @trashable_deleted_collection ||= collection.deleted
          end

          def base_query
            collection
          end

          def collection
            @collection ||= Decidim::Cms::KnowledgeBase::OrganizationKnowledgeItems.new(current_organization).query
          end

          def resource_index_path
            knowledge_index_path
          end

          def resource_trash_path
            manage_trash_knowledge_index_path
          end

          def categories_options
            categories_list.all
                           .sort_by { |cat| translated_attribute(cat.general_category).to_s.downcase }
                           .map do |cat|
              [
                "#{if general_categories_list_o.include?(cat.general_category.to_sym)
                     "(#{I18n.t("decidim.admin.knowledge.viewers_types.organizers")}) #{I18n.t("categories.organizers.#{cat.general_category}",
                            scope: "decidim.cms.navigations.admin.knowledge")}"
                   else
                     "(#{I18n.t("decidim.admin.knowledge.viewers_types.volunteers")}) #{I18n.t("categories.volunteers.#{cat.general_category}",
                            scope: "decidim.cms.navigations.admin.knowledge")}"
                   end} - #{translated_attribute(cat.title)}",
                cat.id
              ]
            end.sort_by { |category| ActiveSupport::Inflector.transliterate(category.first).to_s.downcase }
          end

          def organizer_category_ids
            categories_list.select(:id).where(general_category: general_categories_list_o.values).pluck(:id)
          end
        end
      end
    end
  end
end
