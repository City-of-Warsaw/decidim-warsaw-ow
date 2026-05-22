# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class NewsVersionsController < ApplicationController

          helper_method :current_news, :previous_meta_image, :previous_news, :version

          def restore
            Decidim::Volunteering::News::Admin::RestoreNewsVersion.call(current_news, version, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("news.restore_version.success", scope: "decidim.admin")
                redirect_to news_index_path
              end

              on(:invalid) do |errors|
                flash.now[:alert] = errors || I18n.t("news.restore_version.error", scope: "decidim.admin")
                render :show
              end
            end
          end

          private

          def current_news
            @current_news ||= Decidim::Volunteering::News::News.find(params[:news_id])
          end

          def previous_news
            @previous_news ||= version.reify
          end

          def previous_meta_image
            return if version.additional_data["meta_image_blob_id"].blank?

            ActiveStorage::Blob.find(version.additional_data["meta_image_blob_id"])
          end

          def version
            @version ||= current_news.versions.find(params[:id] || params[:version_id])
          end
        end
      end
    end
  end
end
