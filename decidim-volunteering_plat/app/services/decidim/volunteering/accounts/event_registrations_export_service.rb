# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Service for exporting event registrations data
      class EventRegistrationsExportService
        include ActionView::Helpers::TranslationHelper
        include Decidim::Volunteering::PdfExportTitleHelper

        attr_reader :registrations, :format, :filename_base, :event, :offer, :block

        def initialize(registrations, format:, filename_base: 'event_registrations', event: nil, offer: nil, block: nil)
          @registrations = registrations
          @format = format
          @filename_base = filename_base
          @event = event
          @offer = offer
          @block = block
        end

        def call
          export_data = prepare_export_data
          
          title = if format.to_s.downcase == 'pdf' && event.present? && offer.present?
                    build_event_registrations_title(
                      event: event,
                      offer: offer,
                      count: registrations.size,
                      block: block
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
          registrations.map do |registration|
            application = registration.offer_application
            user = application.user
            
            [
              application.first_name.presence || user.additional_data&.first_name || '',
              application.last_name.presence || user.additional_data&.last_name || '',
              user.email || '',
              application.phone_number.presence || user.additional_data&.phone_number || ''
            ]
          end
        end

        def filename_with_timestamp
          timestamp = Time.current.strftime('%Y%m%d_%H%M%S')
          "#{filename_base}_#{timestamp}"
        end
      end
    end
  end
end
