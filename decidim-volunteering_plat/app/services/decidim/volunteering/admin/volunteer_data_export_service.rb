# frozen_string_literal: true

module Decidim
  module Volunteering
    module Admin
      # Service for exporting volunteer data according to requirements 1.4.42
      class VolunteerDataExportService
        include ActionView::Helpers::TranslationHelper
        include Decidim::Volunteering::PdfExportTitleHelper

        attr_reader :volunteer, :applications, :format

        def initialize(volunteer:, applications:, format:)
          @volunteer = volunteer
          @applications = applications
          @format = format.to_s.downcase
        end

        def call
          export_data = prepare_export_data
          
          title = if format == 'pdf'
                    build_volunteer_data_export_title(volunteer: volunteer)
                  end
          
          service = Decidim::DataExportService.new(
            data: export_data[:rows],
            headers: export_data[:headers],
            format: format,
            filename: filename_with_timestamp,
            title: title
          )
          
          {
            content: service.call,
            filename: service.filename_with_extension,
            content_type: service.content_type
          }
        end

        private

        def prepare_export_data
          headers = [
            I18n.t("volunteers_data.export.headers.volunteer_id", scope: "decidim.volunteering.admin"),
            I18n.t("volunteers_data.export.headers.volunteer_name", scope: "decidim.volunteering.admin"),
            I18n.t("volunteers_data.export.headers.volunteer_email", scope: "decidim.volunteering.admin"),
            I18n.t("volunteers_data.export.headers.organizer_id", scope: "decidim.volunteering.admin"),
            I18n.t("volunteers_data.export.headers.organizer_name", scope: "decidim.volunteering.admin"),
            I18n.t("volunteers_data.export.headers.offer_name", scope: "decidim.volunteering.admin"),
            I18n.t("volunteers_data.export.headers.data_shared_at", scope: "decidim.volunteering.admin"),
            I18n.t("volunteers_data.export.headers.shared_data_scope", scope: "decidim.volunteering.admin")
          ]

          rows = applications.map do |application|
            [
              volunteer.id,
              "#{volunteer.additional_data&.first_name} #{volunteer.additional_data&.last_name}",
              volunteer.email,
              application.offer.institution.id,
              application.offer.institution.name,
              application.offer.title[I18n.locale.to_s] || application.offer.title.values.first,
              application.created_at.strftime("%d.%m.%Y %H:%M"),
              shared_data_scope
            ]
          end

          { headers: headers, rows: rows }
        end

        def shared_data_scope
          I18n.t("volunteers_data.export.shared_data_scope_text", scope: "decidim.volunteering.admin")
        end

        def filename_with_timestamp
          timestamp = Time.current.strftime("%Y%m%d_%H%M%S")
          volunteer_name = "#{volunteer.additional_data&.first_name}_#{volunteer.additional_data&.last_name}".parameterize
          "dane_wolontariusza_#{volunteer_name}_#{timestamp}"
        end
      end
    end
  end
end
