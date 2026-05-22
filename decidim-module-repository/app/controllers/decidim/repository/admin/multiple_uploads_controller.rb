# frozen_string_literal: true

module Decidim
  module Repository
    module Admin
      class MultipleUploadsController < ApplicationController

        helper FilesHelper

        include FilesHelper
        include Decidim::Repository::Admin::FilesBreadcrumbs

        def new
          enforce_permission_to(:manage, :repository)
          @form = form(Decidim::Repository::Admin::MultipleFilesForm).instance
        end

        def create
          enforce_permission_to(:manage, :repository)
          @form = form(Decidim::Repository::Admin::MultipleFilesForm).from_params(params.merge({ decidim_repository_folder_id: params[:folder_id] }))
          CreateMultipleFiles.call(@form, current_user) do
            on(:ok) do
              flash[:notice] = I18n.t("repository.multiple_files.create.success", scope: "decidim.admin")
              redirect_to files_submit_redirect_path
            end

            on(:invalid) do
              flash.now[:alert] = I18n.t("repository.multiple_files.create.error", scope: "decidim.admin")
              render :new
            end
          end
        end
      end
    end
  end
end
