# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      # Service for exporting event participants data
      class EventParticipantsExportService
        include ActionView::Helpers::TranslationHelper
        include Decidim::Volunteering::PdfExportTitleHelper

        attr_reader :participants, :format, :filename_base, :event

        def initialize(participants, format:, filename_base: 'event_participants', event: nil)
          @participants = participants
          @format = format.to_s.downcase
          @filename_base = filename_base
          @event = event
        end

        def call
          export_data = prepare_export_data
          
          title = if format == 'pdf' && event.present?
                    build_event_participants_title(
                      event: event,
                      count: participants.size
                    )
                  end
          
          Decidim::DataExportService.new(
            data: export_data[:rows],
            headers: export_data[:headers],
            format: format,
            filename: filename_with_timestamp,
            title: title
          ).call
        end

        def content_type
          Decidim::DataExportService.new(
            data: [],
            headers: [],
            format: format,
            filename: filename_base
          ).content_type
        end

        def filename_with_extension
          export_service = Decidim::DataExportService.new(
            data: [],
            headers: [],
            format: format,
            filename: filename_with_timestamp
          )
          export_service.filename_with_extension
        end

        private

        def prepare_export_data
          {
            headers: export_headers,
            rows: export_rows
          }
        end

        def export_headers
          [
            I18n.t('first_name', scope: 'decidim.volunteering.accounts.export'),
            I18n.t('last_name', scope: 'decidim.volunteering.accounts.export'),
            I18n.t('email', scope: 'decidim.volunteering.accounts.export'),
            I18n.t('phone', scope: 'decidim.volunteering.accounts.export')
          ]
        end

        def export_rows
          participants.map do |participant|
            [
              participant.first_name || '',
              participant.last_name || '',
              participant.email || '',
              participant.telephone_number || ''
            ]
          end
        end

        def filename_with_timestamp
          timestamp = Time.current.strftime("%Y%m%d_%H%M%S")
          "#{filename_base}_#{timestamp}"
        end
      end
    end
  end
end
