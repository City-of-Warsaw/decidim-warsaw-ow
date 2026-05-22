# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Service for exporting accepted volunteers data
      class AcceptedVolunteersExportService
        include ActionView::Helpers::TranslationHelper
        include Decidim::Volunteering::PdfExportTitleHelper

        attr_reader :applications, :format, :filename_base, :offer

        def initialize(applications, format:, filename_base: 'accepted_volunteers', offer: nil)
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
                    build_accepted_volunteers_title(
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
            I18n.t('phone', scope: 'decidim.volunteering.accounts.export'),
            I18n.t('positions', scope: 'decidim.volunteering.admin.accepted_volunteers'),
            I18n.t('task_teams', scope: 'decidim.volunteering.admin.accepted_volunteers'),
            I18n.t('tags', scope: 'decidim.volunteering.admin.accepted_volunteers'),
            I18n.t('acceptance_date', scope: 'decidim.volunteering.admin.accepted_volunteers')
          ]
        end

        def export_rows
          applications.map do |application|
            [
              application.user.additional_data&.first_name || '',
              application.user.additional_data&.last_name || '',
              application.user.email || '',
              application.user.additional_data&.phone_number || '',
              get_positions_for_application(application),
              get_task_teams_for_application(application),
              get_tags_for_application(application),
              format_acceptance_date(application)
            ]
          end
        end

        def filename_with_timestamp
          timestamp = Time.current.strftime('%Y%m%d_%H%M%S')
          "#{filename_base}_#{timestamp}"
        end

        def get_application_for_volunteer(accepted_volunteer)
          Decidim::Volunteering::Offers::OfferApplication.find_by(
            decidim_user_id: accepted_volunteer.user.id,
            decidim_volunteering_offer_id: accepted_volunteer.offer.id
          )
        end

        def get_positions_for_application(application)
        positions = application.positions
        return "" if positions.empty?
        positions.map { |position| position.title["pl"] || position.title["en"] || "" }.join(", ")
      end

        def get_task_teams_for_application(application)
          members = Decidim::Volunteering::Offers::OfferTaskTeamMember.where(decidim_user_id: application.user.id)
          team_names = members.map(&:offer_task_team)
                             .select { |team| team.decidim_volunteering_offer_id == application.decidim_volunteering_offer_id }
                             .map(&:name)
          
          team_names.join(', ')
        end

        def get_tags_for_application(application)
          return '' unless application

          tag_names = application.offer_tags.map(&:name)
          tag_names.join(', ')
        end

        def format_acceptance_date(application)
          accepted_status = application.status_history.find { |status| status["status"] == "accepted" }
          return '' unless accepted_status

          Time.zone.parse(accepted_status["changed_at"]).strftime('%Y-%m-%d %H:%M')
        rescue
          ''
        end
      end
    end
  end
end
