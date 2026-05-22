# frozen_string_literal: true

module Decidim
  module Volunteering
    module Admin
      class WeeklySummaryMailer < Decidim::ApplicationMailer
        helper TranslatableAttributes

        # Sends weekly summary of changes to admin
        # EMAIL_PODSUMOWANIE_ZMIAN_A
        # @param admin [Decidim::User] admin user
        # @param organization [Decidim::Organization] organization
        # @param summary_data [Hash] hash containing:
        #   - new_offers: array of new offers
        #   - updated_offers: array of updated offers (excluding newly created)
        #   - new_institutions: array of new institutions
        #   - updated_institutions: array of updated institutions (excluding newly created)
        def send_weekly_summary(admin, organization, summary_data)
          @admin = admin
          @organization = organization
          @new_offers = summary_data[:new_offers]
          @updated_offers = summary_data[:updated_offers]
          @new_institutions = summary_data[:new_institutions]
          @updated_institutions = summary_data[:updated_institutions]

          subject = I18n.t("subject", scope: "decidim.volunteering.mailers.weekly_summary")

          mail(to: @admin.email, subject: subject)
        end
      end
    end
  end
end
