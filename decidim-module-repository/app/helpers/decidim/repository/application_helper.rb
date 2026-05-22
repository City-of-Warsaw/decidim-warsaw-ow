# frozen_string_literal: true

module Decidim
  module Repository
    # Custom helpers, scoped to the repository engine.
    #
    module ApplicationHelper

      def active_storage_blob_path(blob, disposition: "attachment")
        decidim_repository.blob_path(blob.signed_id, filename: blob.filename, disposition:)
      end

      def active_storage_blob_url(blob, disposition: "attachment")
        decidim_repository.blob_url(blob.signed_id, filename: blob.filename, disposition:)
      end
    end
  end
end
