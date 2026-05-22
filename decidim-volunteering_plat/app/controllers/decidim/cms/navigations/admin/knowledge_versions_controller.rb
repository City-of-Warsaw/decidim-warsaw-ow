# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      module Admin
        class KnowledgeVersionsController < ApplicationController
          helper_method :current_knowledge_item, :previous_main_category, :previous_meta_image, :previous_knowledge_item, :version

          def show
            enforce_permission_to(:read_version, :knowledge)

            render "decidim/cms/navigations/admin/knowledge/knowledge_versions/show"
          end

          def restore
            enforce_permission_to(:restore_version, :knowledge)
            Decidim::Cms::Navigations::Admin::RestoreKnowledgeItemVersion.call(current_knowledge_item, version, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("knowledge.restore_version.success", scope: "decidim.admin")
                redirect_to knowledge_index_path
              end

              on(:invalid) do |errors|
                flash.now[:alert] = errors || I18n.t("knowledge.restore_version.error", scope: "decidim.admin")
                render :show
              end
            end
          end

          private

          def current_knowledge_item
            @current_knowledge_item ||= Decidim::Cms::Navigations::KnowledgeItem.find(params[:knowledge_id])
          end

          def previous_knowledge_item
            @previous_knowledge_item ||= version.reify
          end

          def previous_meta_image
            return if version.additional_data["meta_image_blob_id"].blank?

            ActiveStorage::Blob.find(version.additional_data["meta_image_blob_id"])
          end

          def previous_main_category
            return if version.additional_data["category_id"].blank?

            Decidim::Cms::Navigations::KnowledgeCategories.find(version.additional_data["category_id"])
          end

          def version
            @version ||= current_knowledge_item.versions.find(params[:id] || params[:version_id])
          end
        end
      end
    end
  end
end
