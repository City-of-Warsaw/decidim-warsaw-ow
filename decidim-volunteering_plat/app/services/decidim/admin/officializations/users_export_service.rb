# frozen_string_literal: true

module Decidim
  module Admin
    module Officializations
      # Builds the participants list export (CSV or Excel) from an already filtered user relation.
      # Column order and labels follow the admin participants table.
      class UsersExportService
        def initialize(users:, format:)
          @users = users
          @format = format.to_s.downcase
        end

        def call
          exported = Decidim::DataExportService.new(
            data: rows,
            headers:,
            format:,
            filename:
          )

          {
            content: exported.call,
            filename: exported.filename_with_extension,
            content_type: exported.content_type
          }
        end

        private

        attr_reader :users, :format

        def headers
          [
            I18n.t("decidim.admin.officializations.email"),
            I18n.t("decidim.admin.officializations.first_name"),
            I18n.t("decidim.admin.officializations.last_name"),
            I18n.t("decidim.admin.officializations.role"),
            I18n.t("decidim.admin.officializations.blocked_at"),
            I18n.t("decidim.admin.officializations.index.created_at"),
            I18n.t("decidim.admin.officializations.mfa_status")
          ]
        end

        def rows
          users.map { |user| row_for(user) }
        end

        def row_for(user)
          [
            user.email,
            user.additional_data&.first_name,
            user.additional_data&.last_name,
            role_label(user),
            format_timestamp(user.blocked_at),
            format_timestamp(user.created_at),
            mfa_label(user)
          ]
        end

        # The participants table shows only the first role.
        def role_label(user)
          role = user.roles.first
          return if role.blank?

          I18n.t("decidim.admin.models.user.fields.roles.#{role}", default: role)
        end

        def mfa_label(user)
          key = user.additional_data&.mfa_enabled? ? "enabled" : "disabled"
          I18n.t("decidim.volunteering.admin.users.mfa_status.#{key}")
        end

        def format_timestamp(value)
          return if value.blank?

          I18n.l(value, format: :short)
        end

        def filename
          "uzytkownicy_#{Time.current.strftime("%Y%m%d_%H%M%S")}"
        end
      end
    end
  end
end
