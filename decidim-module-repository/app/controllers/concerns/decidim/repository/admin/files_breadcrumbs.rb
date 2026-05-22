# frozen_string_literal: true

module Decidim
  module Repository
    module Admin
      module FilesBreadcrumbs
        extend ActiveSupport::Concern
        included do

          add_breadcrumb_item_from_menu :admin_repository_menu
          before_action :set_component_breadcrumbs

          def folder
            @folder ||= Decidim::Repository::Folder.find(params[:folder_id])
          end

          def set_component_breadcrumbs
            controller_breadcrumb_items << {
              label: folder.title,
              url: decidim_admin_repository.folder_files_path(folder),
              active: true
            } if params[:folder_id].present?

            controller_breadcrumb_items << {
              label: file.title,
            } if params[:id].present?
          end
        end
      end
    end
  end
end
