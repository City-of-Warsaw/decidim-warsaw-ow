# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        # Builds the organizations list export (CSV or Excel) from an already filtered relation.
        # Column order and labels follow the admin organizations table.
        class InstitutionsExportService
          REGON_COLUMN = 2

          def initialize(institutions:, format:)
            @institutions = institutions
            @format = format.to_s.downcase
          end

          def call
            exported = Decidim::DataExportService.new(
              data: rows,
              headers:,
              format:,
              filename:,
              text_columns: [REGON_COLUMN]
            )

            {
              content: exported.call,
              filename: exported.filename_with_extension,
              content_type: exported.content_type
            }
          end

          private

          attr_reader :institutions, :format

          def headers
            [
              I18n.t("activerecord.attributes.decidim/volunteering/accounts/institution.name"),
              I18n.t("activerecord.attributes.decidim/volunteering/accounts/institution.short_name"),
              I18n.t("activerecord.attributes.decidim/volunteering/accounts/institution.regon"),
              I18n.t("activerecord.attributes.decidim/volunteering/accounts/institution.is_branch"),
              I18n.t("activerecord.attributes.decidim/volunteering/accounts/institution.status"),
              I18n.t("decidim.admin.institutions.index.verification_date"),
              I18n.t("decidim.admin.institutions.index.created_at")
            ]
          end

          def rows
            institutions.map { |institution| row_for(institution) }
          end

          def row_for(institution)
            [
              institution.name,
              institution.short_name,
              institution.regon,
              branch_label(institution),
              status_label(institution),
              verification_label(institution),
              I18n.l(institution.created_at, format: :decidim_short)
            ]
          end

          def branch_label(institution)
            key = institution.is_branch? ? "branch_institution" : "main_institution"
            I18n.t("decidim.admin.institutions.common.#{key}")
          end

          # Same label as the status cell on the organizations table.
          def status_label(institution)
            I18n.t(institution.status, scope: "activemodel.attributes.institution.status_options")
          end

          def verification_label(institution)
            return I18n.t("decidim.admin.institutions.index.never_verified") if institution.verification_date.blank?

            I18n.l(institution.verification_date, format: :decidim_short)
          end

          def filename
            "organizacje_#{Time.current.strftime("%Y%m%d_%H%M%S")}"
          end
        end
      end
    end
  end
end
