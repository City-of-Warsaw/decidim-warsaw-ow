# frozen_string_literal: true

module Decidim
  module Repository
    module Admin
      class FoldersController < ApplicationController
        include Decidim::Repository::Admin::Filterable

        helper ApplicationHelper
        helper FilterableHelper

        helper_method :folder

        layout "decidim/admin/repository"

        add_breadcrumb_item_from_menu :admin_repository_menu
        before_action :set_breadcrumbs

        def index
          enforce_permission_to(:read, :repository)
          @folders = filtered_collection
        end

        def folder_list
          enforce_permission_to(:read, :repository)
          @folders = filtered_collection.order(title: :asc).page(params[:page]).per(params[:per_page].presence || 99999)
          return unless request.format.json?

          render json: {
            folders: @folders.map do |folder|
              {
                id: folder.id,
                title: folder.title
              }
            end,
            total: @folders.total_count
          }
        end

        def show
          enforce_permission_to(:manage, :repository)
        end

        def new
          enforce_permission_to(:manage, :repository)
          @form = form(Decidim::Repository::Admin::FolderForm).instance
        end

        def edit
          enforce_permission_to(:manage, :repository)
          @form = form(Decidim::Repository::Admin::FolderForm).from_model(folder)
        end

        def create
          enforce_permission_to(:manage, :repository)
          @form = form(Decidim::Repository::Admin::FolderForm).from_params(params)

          Decidim::Repository::Admin::CreateFolder.call(@form) do
            on(:ok) do
              flash[:notice] = I18n.t("repository.folders.create.success", scope: "decidim.admin")
              redirect_to decidim_admin_repository.folders_path
            end

            on(:invalid) do
              flash.now[:alert] = I18n.t("repository.folders.create.error", scope: "decidim.admin")
              render :new
            end
          end
        end

        def update
          enforce_permission_to(:manage, :repository)
          @form = form(Decidim::Repository::Admin::FolderForm).from_params(params)

          Decidim::Repository::Admin::UpdateFolder.call(@form, folder) do
            on(:ok) do
              flash[:notice] = I18n.t("repository.folders.update.success", scope: "decidim.admin")
              redirect_to decidim_admin_repository.folders_path
            end

            on(:invalid) do
              flash.now[:alert] = I18n.t("repository.folders.update.error", scope: "decidim.admin")
              render :edit
            end
          end
        end

        def destroy
          enforce_permission_to(:manage, :repository)
          Decidim::Repository::Admin::RemoveFolder.call(folder, current_user) do
            on(:ok) do
              flash[:notice] = I18n.t("repository.folders.destroy.success", scope: "decidim.admin")
            end

            on(:invalid) do
              flash.now[:alert] = I18n.t("repository.folders.destroy.error", scope: "decidim.admin")
            end

            redirect_back(fallback_location: decidim_admin_repository.folders_path)
          end
        end

        private

        def collection
          @collection ||= Decidim::Repository::Folder.where(organization: current_organization).alphabetical
        end

        def folder
          @folder ||= Decidim::Repository::Folder.find(params[:id])
        end

        def set_breadcrumbs
          return unless params[:id]

          controller_breadcrumb_items << {
            label: folder.title
          }
        end
      end
    end
  end
end
