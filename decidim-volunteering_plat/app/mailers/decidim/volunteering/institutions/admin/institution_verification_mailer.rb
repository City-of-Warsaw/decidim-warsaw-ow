# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class InstitutionVerificationMailer < Decidim::ApplicationMailer
          helper TranslatableAttributes
          helper_method :decidim_url

          def institution_approved(institution:, verifier:)
            @institution = institution
            @verifier = verifier
            @organization = institution.organization
            @login_url = decidim_url(@organization)

            # Send to all active organizers in this institution
            organizers_emails = institution.active_organizers.joins(:user).pluck('decidim_users.email')

            return if organizers_emails.empty?

            I18n.with_locale(locale_for_organization) do
              @institution_name = institution_name_translated
              @organization_name_translated = organization_name_translated

              mail(
                to: organizers_emails,
                subject: I18n.t(
                  "decidim.volunteering.admin.verification_mailer.institution_approved.subject",
                  organization_name: @organization_name_translated,
                  institution_name: @institution_name
                )
              )
            end
          end

          def institution_rejected(institution:, verifier:, comment:)
            @institution = institution
            @verifier = verifier
            @organization = institution.organization
            @rejection_comment = comment
            @login_url = decidim_url(@organization)

            # Send to all active organizers in this institution
            organizers_emails = institution.active_organizers.joins(:user).pluck('decidim_users.email')

            return if organizers_emails.empty?

            # Set locale to Polish or organization's default
            I18n.with_locale(locale_for_organization) do
              @institution_name = institution_name_translated
              @organization_name_translated = organization_name_translated

              mail(
                to: organizers_emails,
                subject: I18n.t(
                  "decidim.volunteering.admin.verification_mailer.institution_rejected.subject",
                  organization_name: @organization_name_translated,
                  institution_name: @institution_name
                )
              )
            end
          end

          ## EMAIL_REJESTRACJA_ZASTRZEŻENIA_O
          def institution_changes_requested(institution:, verifier:, comment:)
            @institution = institution
            @verifier = verifier
            @organization = institution.organization
            @changes_comment = comment
            @login_url = decidim_url(@organization)

            organizers_emails = institution.active_organizers.joins(:user).pluck('decidim_users.email')

            return if organizers_emails.empty?

            I18n.with_locale(locale_for_organization) do
              @institution_name = institution_name_translated
              @organization_name_translated = organization_name_translated

              mail(
                to: organizers_emails,
                subject: I18n.t("decidim.volunteering.admin.verification_mailer.institution_changes_requested.subject")
              )
            end
          end

          def send_new_institution_to_admin(admin, institution)
            @admin = admin
            @institution = institution
            @organization = institution.organization

            I18n.with_locale(locale_for_organization) do
              @institution_name = institution_name_translated

              subject = I18n.t("subject", scope: "decidim.volunteering.admin.verification_mailer.admin_new_institution")

              mail(to: @admin.email, subject:)
            end
          end

          private

          def institution_name_translated
            name = @institution.name
            return name unless name.is_a?(Hash)

            name["pl"] || name["en"] || name.values.first
          end

          def organization_name_translated
            name = @organization.name
            return name unless name.is_a?(Hash)

            name["pl"] || name["en"] || name.values.first
          end

          def locale_for_organization
            org_locale = @organization.default_locale&.to_sym
            return org_locale if org_locale && I18n.available_locales.include?(org_locale)

            :pl
          end

          def decidim_url(organization)
            protocol = Rails.application.config.force_ssl ? "https://" : "http://"
            "#{protocol}#{organization.host}"
          end
        end
      end
    end
  end
end
