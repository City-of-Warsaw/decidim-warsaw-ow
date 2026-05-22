# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class NewsPublicationsController < ApplicationController

          def create
            PublishNews.call(news, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("news.publish.success", scope: "decidim.admin")
              end

              on(:invalid) do
                flash[:alert] = I18n.t("news.publish.error", scope: "decidim.admin")
              end

              redirect_back(fallback_location: news_index_path)
            end
          end

          def destroy
            UnpublishNews.call(news, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("news.unpublish.success", scope: "decidim.admin")
              end

              on(:invalid) do
                flash[:alert] = I18n.t("news.unpublish.error", scope: "decidim.admin")
              end

              redirect_back(fallback_location: news_index_path)
            end
          end

          private

          def news
            @news ||= Decidim::Volunteering::News::News.find(params[:news_id])
          end
        end
      end
    end
  end
end
