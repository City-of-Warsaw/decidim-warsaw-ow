# frozen_string_literal: true

module Decidim
  module Repository
    module AdminLog
      class FolderPresenter < Decidim::Log::BasePresenter

        private

        def action_string
          case action
          when "create", "update", "destroy"
            "decidim.repository.admin.admin_log.folder.#{action}"
          else
            super
          end
        end

        def fields_mapping
          {
            title: :i18n
          }
        end

        def i18n_labels_scope
          "activemodel.attributes.folder"
        end

        def diff_actions
          super + %w(update)
        end
      end
    end
  end
end
