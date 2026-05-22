# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class NewsController < Decidim::Volunteering::News::Admin::ApplicationController

          include Decidim::Volunteering::News::Admin::Filterable
          include Decidim::Paginable
          include Decidim::VolunteeringPlat::TrashableResources

          layout "decidim/admin/news/news_list"

          helper_method :news, :collection

          add_breadcrumb_item_from_menu :admin_news_menu
          before_action :set_breadcrumbs

          def index
            enforce_permission_to(:read, :news_list)
            @news_list = filtered_collection.sort_by_publish_date.active
          end

          def new
            enforce_permission_to(:create, :news)

            # Check if we have copy data in session
            if session[:copy_data].present?
              knowledge_item = Decidim::Cms::Navigations::KnowledgeItem.find(session.dig(:copy_data, :id))
              params = {
                title: knowledge_item.title,
                body: knowledge_item.body,
                slug: knowledge_item.slug,
                visibility_start_date: news.visibility_start_date,
                visibility_end_date: news.visibility_end_date
              }
              @form = form(Decidim::Volunteering::News::Admin::NewsForm).from_params(params)
              # Clear session data after using it
              session.delete(:copy_data)
            else
              @form = form(Decidim::Volunteering::News::Admin::NewsForm).instance
            end
          end

          def create
            enforce_permission_to(:create, :news)
            @form = form(Decidim::Volunteering::News::Admin::NewsForm).from_params(params)
            CreateNews.call(@form, current_organization, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("news.create.success", scope: "decidim.admin")
                redirect_to news_index_path
              end

              on(:invalid) do
                flash[:alert] = I18n.t("news.create.error", scope: "decidim.admin")
                render :new
              end
            end
          end

          def edit
            enforce_permission_to(:edit, :news)
            @form = form(Decidim::Volunteering::News::Admin::NewsForm).from_model(news)
            render layout: "decidim/admin/news/news"
          end

          def update
            enforce_permission_to(:edit, :news)
            @form = form(Decidim::Volunteering::News::Admin::NewsForm).from_params(params, news_id: news.id)
            UpdateNews.call(@form, news) do
              on(:ok) do
                flash[:notice] = I18n.t("news.update.success", scope: "decidim.admin")
                redirect_to news_index_path
              end

              on(:invalid) do
                flash[:alert] = I18n.t("news.update.error", scope: "decidim.admin")
                render :edit
              end
            end
          end

          def clone
            enforce_permission_to(:create, :news)
            original = news
            attributes = original.attributes.except("id", "slug", "created_at", "updated_at", "published_at")
            @form = form(Decidim::Volunteering::News::Admin::NewsForm).from_params(attributes)
            render :new
          end

          def copy_to_knowledge_base
            enforce_permission_to(:create, :knowledge_base)
            session[:copy_data] = { id: news.id }

            redirect_to decidim_cms_navigations_admin.new_knowledge_path
          end

          def destroy
            enforce_permission_to(:destroy, :news)

            @news = Decidim::Volunteering::News::News.find(params[:id])
            RemoveNews.call(@news, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("news.destroy.success", scope: "decidim.admin")
                redirect_to manage_trash_news_index_path
              end

              on(:invalid) do
                flash[:alert] = I18n.t("news.destroy.error", scope: "decidim.admin")
                redirect_back(fallback_location: manage_trash_news_index_path)
              end
            end
          end

          def bulk_delete
            enforce_permission_to(:destroy, :news)

            @news = Decidim::Volunteering::News::News.where(id: params[:news_ids])

            RemoveNewsCollection.call(@news, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("news.bulk_destroy.success", scope: "decidim.admin")
                redirect_to manage_trash_news_index_path
              end

              on(:invalid) do
                flash[:alert] = I18n.t("news.bulk_destroy.error", scope: "decidim.admin")
                redirect_back(fallback_location: manage_trash_news_index_path)
              end
            end
          end

          def archive
            enforce_permission_to(:archive, :news)
            @news = Decidim::Volunteering::News::News.find(params[:id])
            Decidim::Volunteering::News::Admin::ArchiveNews.call(@news, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("news.archive.success", scope: "decidim.admin")
                redirect_back(fallback_location: news_index_path)
              end

              on(:invalid) do
                flash[:notice] = I18n.t("news.archive.error", scope: "decidim.admin")
                redirect_back(fallback_location: news_index_path)
              end
            end
          end

          private

          def base_query
            collection
          end

          def news
            return Decidim::Volunteering::News::News.new unless params[:id]

            @news ||= collection.where(slug: params[:id]).or(collection.where(id: params[:id])).first
          end

          def trashable_deleted_resource_type
            :news
          end

          def trashable_deleted_resource
            @trashable_deleted_resource ||= news
          end

          def trashable_deleted_resources
            @trashable_deleted_resources ||= Decidim::Volunteering::News::News.where(id: params[:news_ids])
          end

          def trashable_deleted_collection
            @trashable_deleted_collection ||= filtered_collection.deleted
          end

          def resource_index_path
            news_index_path
          end

          def resource_trash_path
            manage_trash_news_index_path
          end

          def set_breadcrumbs
            controller_breadcrumb_items << {
              label: translated_attribute(news.title)
            } if params[:id]
          end
        end
      end
    end
  end
end
