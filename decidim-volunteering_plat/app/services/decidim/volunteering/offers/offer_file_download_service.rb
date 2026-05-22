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

          return @application.accepted_application_status? if file.shared_to_all?

          return @application.positions.pluck(:id).intersect?(file.shared_position_ids) if file.shared_to_positions?

          return @application.user.task_teams_for(offer).pluck(:id).intersect?(file.shared_task_team_ids) if file.shared_to_task_teams?

          false
        end

        def file_attached?
          file.offer_file.attached?
        end
      end
    end
  end
end
