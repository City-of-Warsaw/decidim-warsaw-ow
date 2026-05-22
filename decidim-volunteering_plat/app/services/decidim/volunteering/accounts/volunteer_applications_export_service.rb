# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Service for exporting volunteer applications data
      class VolunteerApplicationsExportService
        include ActionView::Helpers::TranslationHelper
        include Decidim::VolunteeringPlat::DataFormattingHelper
        include Decidim::Volunteering::PdfExportTitleHelper

        attr_reader :applications, :format, :filename_base, :offer

        def initialize(applications, format:, filename_base: 'volunteer_applications', offer: nil)
          @applications = applications
          @format = format
          @filename_base = filename_base
          @offer = offer
        end

        def call
          export_data = prepare_export_data
          
          # Phone number is at index 3, should be treated as text
          text_columns = [3]
          
          title = if format.to_s.downcase == 'pdf' && offer.present?
                    build_volunteer_applications_title(
                      offer: offer,
                      count: applications.size
                    )
                  end
          
          Decidim::DataExportService.new(
            data: export_data[:rows],
            headers: export_data[:headers],
            format: format,
            filename: filename_with_timestamp,
            text_columns: text_columns,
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
          applications.map do |application|
            phone = application.phone_number.presence || application.user.additional_data&.phone_number || ''
            
            [
              application.first_name.presence || application.user.additional_data&.first_name || '',
              application.last_name.presence || application.user.additional_data&.last_name || '',
              application.email.presence || application.user.email || '',
              format_phone_number_for_export(phone)  # Add +48 prefix for recruitment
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
