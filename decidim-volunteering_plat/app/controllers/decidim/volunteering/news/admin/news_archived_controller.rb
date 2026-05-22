# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class NewsArchivedController < ApplicationController

          include Decidim::Volunteering::News::Admin::Filterable
          include Decidim::Paginable

          layout "decidim/admin/news/news_list"
          
          add_breadcrumb_item_from_menu :admin_news_menu
          before_action :set_breadcrumbs

          def index
            enforce_permission_to(:read, :news_archived_list)
            @news ||= filtered_collection
          end

          def restore
            enforce_permission_to(:restore, :news)
            Decidim::Volunteering::News::Admin::RestoreArchivedNews.call(news, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("news.restore_archived.success", scope: "decidim.admin")
                redirect_to archived_news_index_path
              end

              on(:invalid) do
                flash[:alert] = I18n.t("news.restore_archived.error", scope: "decidim.admin")
                redirect_to archived_news_index_path
              end
            end
          end

          private

          def base_query
            collection
          end

          def collection
            @collection ||= Decidim::Volunteering::News::Admin::OrganizationNews.new(current_organization).query.archived
          end

          def news
            @news ||= Decidim::Volunteering::News::News.where(slug: params[:archived_news_id]).or(collection.where(id: params[:archived_news_id])).first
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
