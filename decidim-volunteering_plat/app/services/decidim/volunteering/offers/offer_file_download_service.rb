# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferFileDownloadService

        attr_reader :application, :controller, :file

        def initialize(application, file, context = {})
          @application = application
          @file = file
          @context = context
          @controller = context[:controller]
        end

        def download
          blob = file.offer_file.blob

          controller.send_data(
            blob,
            filename: blob.filename.to_s,
            type: blob.content_type,
            disposition: "attachment"
          )
        end

        def can_download?
          return false unless @application.present? && @file.present? && file_attached?

          OfferRepositoryAccessQuery.accessible_for?(
            application: @application,
            share_config: file.inherited_share
          )
        end

        def file_attached?
          file.offer_file.attached?
        end
      end
    end
  end
end
