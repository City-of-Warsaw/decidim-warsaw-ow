# frozen_string_literal: true

module Decidim
  module Repository
    module Admin
      class MultipleFilesForm < Decidim::Form

        include AttachmentAttributes
        include Decidim::HasUploadValidations

        attachments_attribute :files

        attribute :attachment, ::Decidim::AttachmentForm
        attribute :decidim_repository_folder_id, Integer
      end
    end
  end
end
