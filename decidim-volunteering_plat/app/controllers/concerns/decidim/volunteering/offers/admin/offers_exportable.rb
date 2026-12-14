# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Shared CSV and Excel export for the active, archived and deleted offer lists.
        module OffersExportable
          extend ActiveSupport::Concern

          EXPORT_FORMATS = %w(csv xlsx).freeze

          def export
            enforce_permission_to(:export, :volunteering_offers)

            export_format = params[:export_format].to_s.downcase
            unless EXPORT_FORMATS.include?(export_format)
              head :unprocessable_content
              return
            end

            offers = filtered_offers_scope
            result = OffersExportService.new(
              offers:,
              format: export_format,
              filename_prefix: export_filename_prefix
            ).call
            log_offers_export(export_format, offers.size)

            content = export_format == "csv" ? "\uFEFF#{result[:content]}" : result[:content]
            send_data content,
                      filename: result[:filename],
                      type: result[:content_type],
                      disposition: "attachment"
          end

          private

          def export_filename_prefix
            "oferty"
          end

          def export_list_name
            "active"
          end

          def log_offers_export(export_format, records_count)
            Decidim::ActionLogger.log(
              "export_offers",
              current_user,
              current_organization,
              nil,
              {
                visibility: "admin-only",
                export_format:,
                filters: export_filters,
                records_count:,
                list: export_list_name
              }
            )
          end

          def export_filters
            ransack_params.slice(
              :title_or_description_cont,
              :status_eq,
              :registration_method_eq,
              :decidim_volunteering_institution_id_eq,
              :created_at_dtgteq,
              :created_at_dtlteq,
              :s
            )
          end
        end
      end
    end
  end
end
