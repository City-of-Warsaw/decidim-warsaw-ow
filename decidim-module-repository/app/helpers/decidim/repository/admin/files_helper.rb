# frozen_string_literal: true

module Decidim
  module Repository
    module Admin
      module FilesHelper

        def maximum_upload_file_size_for_organization
          max_file_size_in_b = Decidim::OrganizationSettings.for(current_organization).upload_maximum_file_size
          (max_file_size_in_b.to_f / 1.megabyte).to_i
        end

        def new_file_submit_path
          return decidim_admin_repository.folder_files_path(params[:folder_id]) if params[:folder_id]

          decidim_admin_repository.files_path
        end

        def new_multiple_files_submit_path
          return decidim_admin_repository.folder_multiple_upload_path(params[:folder_id]) if params[:folder_id]

          decidim_admin_repository.multiple_upload_path
        end

        def files_submit_redirect_path
          return decidim_admin_repository.folder_files_path(params[:folder_id]) if params[:folder_id]

          decidim_admin_repository.files_path
        end

        def data_for_file(file)
          if file.image?
            {
              type: "image",
              url: decidim_repository.blob_path(file.file.signed_id, filename: file.file.filename, disposition: "attachment"),
              alt: file.alt,
              copyright: file.copyright,
              file: file.author
            }
          elsif file.video?
            {
              type: "video",
              url: decidim_repository.blob_path(file.file.signed_id, filename: file.file.filename, disposition: "attachment")
            }
          else
            {
              type: "file",
              url: decidim_repository.blob_path(file.file.signed_id, filename: file.file.filename, disposition: "attachment"),
              filename: file.file.filename,
              name: file.title
            }
          end
        end

        def image_file_path(file)
          decidim_repository.blob_path(file.file.signed_id, filename: file.file.filename, disposition: "attachment")
        end
      end
    end
  end
end
