# frozen_string_literal: true

module Decidim
  module Volunteering
    module Admin
      # Service for exporting all volunteers data according to requirements 1.4.42
      class AllVolunteersExportService
        include ActionView::Helpers::TranslationHelper

        attr_reader :volunteers, :format

        def initialize(volunteers:, format:)
          @volunteers = volunteers
          @format = format.to_s.downcase
        end

        def call
          export_data = prepare_export_data
          
          service = Decidim::DataExportService.new(
            data: export_data[:rows],
            headers: export_data[:headers],
            format: format,
            filename: filename_with_timestamp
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

          # Fix N+1: Preload all applications for all volunteers in one query
          volunteer_ids = volunteers.pluck(:id)
          
          all_applications = Decidim::Volunteering::Offers::OfferApplication
            .joins(:offer)
            .joins("INNER JOIN decidim_volunteering_institutions ON decidim_volunteering_institutions.id = decidim_volunteering_offers.decidim_volunteering_institution_id")
            .where(decidim_user_id: volunteer_ids)
            .includes(:offer, offer: :institution, user: :additional_data)
            .order(created_at: :desc)
          
          applications_by_user = all_applications.group_by(&:decidim_user_id)
          volunteers_by_id = volunteers.includes(:additional_data).index_by(&:id)

          rows = []
          applications_by_user.each do |user_id, apps|
            volunteer = volunteers_by_id[user_id]
            next unless volunteer
            
            apps.each do |application|
              rows << [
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
          end

          { headers: headers, rows: rows }
        end

        def shared_data_scope
          I18n.t("volunteers_data.export.shared_data_scope_text", scope: "decidim.volunteering.admin")
        end

        def filename_with_timestamp
          timestamp = Time.current.strftime("%Y%m%d_%H%M%S")
          "dane_wszystkich_wolontariuszy_#{timestamp}"
        end
      end
    end
  end
end
