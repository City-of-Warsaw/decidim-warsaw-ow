# frozen_string_literal: true

module Decidim
  module Log
    module ValueTypes
      class FolderPresenter < DefaultPresenter

        def present
          return unless value
          return folder.title if folder&.title

          I18n.t("not_found", id: value, scope: "decidim.log.value_types.folder_presenter")
        end

        private

        def folder
          @folder ||= Decidim::Repository::Folder.find_by(id: value)
        end
      end
    end
  end
end
