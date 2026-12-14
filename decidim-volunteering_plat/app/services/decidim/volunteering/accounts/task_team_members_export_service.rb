# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Service for exporting task team members data
      class TaskTeamMembersExportService
        include ActionView::Helpers::TranslationHelper
        include Decidim::Volunteering::PdfExportTitleHelper

        attr_reader :members, :format, :filename_base, :team, :offer

        def initialize(members, format:, filename_base: 'task_team_members', team: nil, offer: nil)
          @members = members
          @format = format
          @filename_base = filename_base
          @team = team
          @offer = offer
        end

        def call
          export_data = prepare_export_data
          
          # Phone number is at index 3, should be treated as text
          text_columns = [3]
          
          title = if format.to_s.downcase == 'pdf' && team.present? && offer.present?
                    build_task_team_members_title(
                      team: team,
                      offer: offer,
                      count: members.size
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
          members.map do |member|
            [
              member.application.user.additional_data&.first_name || '',
              member.application.user.additional_data&.last_name || '',
              member.application.user.email || '',
              member.application.user.additional_data&.phone_number || ''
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
