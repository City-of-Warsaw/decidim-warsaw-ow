# frozen_string_literal: true

module Decidim
  module Repository
    module AdminLog
      class FilePresenter < Decidim::Log::BasePresenter

        private

        def action_string
          case action
          when "create", "update", "delete"
            "decidim.repository.admin.admin_log.file.#{action}"
          else
            super
          end
        end

        def diff_fields_mapping
          {
            alt: :i18n,
            author: :string,
            copyright: :i18n,
            description: :i18n,
            decidim_repository_folder_id: :folder,
            title: :string
          }
        end

        def i18n_labels_scope
          "activemodel.attributes.file"
        end

        def diff_actions
          super + %w(update)
        end
      end
    end
  end
end
