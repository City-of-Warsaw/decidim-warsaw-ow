# frozen_string_literal: true

module Decidim
  module Repository
    module Admin
      class FilesController < ApplicationController
        include Decidim::Repository::Admin::Filterable
        include Decidim::Repository::Admin::FilesBreadcrumbs

        helper ApplicationHelper
        helper FilesHelper
        helper FilterableHelper

        helper_method :file, :folders

        layout "decidim/admin/repository"

        def index
          enforce_permission_to(:read, :repository)
          @files = filtered_collection
        end

        def files_list
          enforce_permission_to(:read, :repository)
          @files = filtered_collection
          @files = if params[:folder_request_id] == '0'
                     @files.where(decidim_repository_folder_id: nil)
                   elsif params[:folder_request_id].present?
                     @files.where(decidim_repository_folder_id: params[:folder_request_id])
                   else
                     @files
                   end
          @files = @files.page(params[:page]).per(params[:per_page].presence || 12)
          if request.format.json?
            return render json: {
              files: @files.map do |file|
                {
                  locale: current_locale,
                  folder_id: file.decidim_repository_folder_id,
                  id: file.id,
                  title: file.title,
                  alt: file.alt && file.alt[current_locale] ? file.alt[current_locale] : nil,
                  url: file.file.attached? ? Rails.application.routes.url_helpers.rails_blob_path(file.file, only_path: true) : nil
                }
              end,
              total: @files.total_count
            }
          end
          render "decidim/repository/admin/files/files_list", layout: false
        end

        def new
          enforce_permission_to(:manage, :repository)
          @form = form(Decidim::Repository::Admin::FileForm).instance
          @form.decidim_repository_folder_id = params[:folder_id] if params[:folder_id]
        end

        def edit
          enforce_permission_to(:manage, :repository)
          @form = form(Decidim::Repository::Admin::FileForm).from_model(file)
        end

        def create
          enforce_permission_to(:manage, :repository)
          @form = form(Decidim::Repository::Admin::FileForm).from_params(params.merge({ decidim_repository_folder_id: params[:folder_id] }))

          Decidim::Repository::Admin::CreateFile.call(@form) do
            on(:ok) do
              flash[:notice] = I18n.t("repository.files.create.success", scope: "decidim.admin")
              redirect_to files_path
            end

            on(:invalid) do
              flash.now[:alert] = I18n.t("repository.files.create.error", scope: "decidim.admin")
              render :new
            end
          end
        end

        def update
          enforce_permission_to(:manage, :repository)
          @form = form(Decidim::Repository::Admin::FileForm).from_params(params)

          command = save_as_copy? ? CreateFileCopy : UpdateFile

          command.call(@form, file) do
            on(:ok) do
              flash[:notice] = if save_as_copy?
                                 I18n.t("repository.files.create.success", scope: "decidim.admin")
                               else
                                 I18n.t("repository.files.update.success", scope: "decidim.admin")
                               end
              redirect_to files_path
            end

            on(:invalid) do
              flash.now[:alert] = if save_as_copy?
                                    I18n.t("repository.files.create.error", scope: "decidim.admin")
                                  else
                                    I18n.t("repository.files.update.error", scope: "decidim.admin")
                                  end
              render :edit
            end
          end
        end

        def destroy
          enforce_permission_to(:manage, :repository)
          Decidim::Repository::Admin::RemoveFile.call(file, current_user) do
            on(:ok) do
              flash[:notice] = I18n.t("repository.files.destroy.success", scope: "decidim.admin")
            end

            on(:invalid) do
              flash.now[:alert] = I18n.t("repository.files.destroy.error", scope: "decidim.admin")
            end

            redirect_back(fallback_location: files_path)
          end
        end

        def bulk_delete
          enforce_permission_to(:manage, :repository)
          Decidim::Repository::Admin::RemoveFiles.call(params[:file_ids], current_user) do
            on(:ok) do
              flash[:notice] = I18n.t("repository.files.destroy.success", scope: "decidim.admin")
            end

            on(:invalid) do
              flash.now[:alert] = I18n.t("repository.files.destroy.error", scope: "decidim.admin")
            end

            redirect_back(fallback_location: files_path)
          end
        end

        private

        def collection
          @collection ||= if params[:folder_id]
                            Decidim::Repository::File.where(organization: current_organization).where(folder: params[:folder_id]).alphabetical
                          else
                            Decidim::Repository::File.where(organization: current_organization).alphabetical
                          end
        end

        def file
          @file ||= Decidim::Repository::File.find(params[:id])
        end

        def folders
          @folders ||= Decidim::Repository::Folder.where(organization: current_organization).alphabetical
        end

        def save_as_copy?
          params[:submit_for_action].present? && params[:submit_for_action] == "save_as_copy"
        end
      end
    end
  end
end
