# frozen_string_literal: true

module Decidim
  module Volunteering
    module Admin
      class WeeklySummaryJob < ApplicationJob
        queue_as :default

        def perform(*args)
          Decidim::Organization.find_each do |organization|
            send_weekly_summary_for_organization(organization)
          end
        end

        private

        def send_weekly_summary_for_organization(organization)
          # Get admins who want to receive weekly summary notifications
          admins = Decidim::Volunteering::NotificationHelper.users_with_notification(
            organization,
            :admin,
            :email_podsumowanie_zmian_a,
            default_value: false
          )

          return if admins.empty?

          # Calculate date range for last week (Monday to Sunday)
          last_monday = Time.zone.now.beginning_of_week - 1.week
          last_sunday = last_monday.end_of_week

          # Collect summary data
          summary_data = collect_summary_data(organization, last_monday, last_sunday)

          # Only send email if there are any changes
          return if summary_data_empty?(summary_data)

          # Send email to each admin
          admins.find_each do |admin|
            with_locale(admin) do
              Decidim::Volunteering::Admin::WeeklySummaryMailer
                .send_weekly_summary(admin, organization, summary_data)
                .deliver_later
            end
          end

          Rails.logger.info "[WeeklySummaryJob] Sent weekly summary to #{admins.count} admins for organization #{organization.name}"
        end

        def collect_summary_data(organization, start_date, end_date)
          # Fetch new offers created in the date range
          new_offers = Decidim::Volunteering::Offer
                         .where(organization: organization)
                         .where(created_at: start_date..end_date)
                         .where.not(status: ["draft", "deleted"])
                         .includes(:institution)
                         .order(created_at: :desc)

          # Fetch updated offers (updated but not created in the range)
          updated_offers = Decidim::Volunteering::Offer
                             .where(organization: organization)
                             .where(updated_at: start_date..end_date)
                             .where.not(created_at: start_date..end_date)
                             .where.not(status: ["draft", "deleted"])
                             .includes(:institution)
                             .order(updated_at: :desc)

          # Fetch new institutions created in the date range
          new_institutions = Decidim::Volunteering::Institutions::Institution
                               .where(organization: organization)
                               .where(created_at: start_date..end_date)
                               .where.not(status: ["draft", "deleted"])
                               .order(created_at: :desc)

          # Fetch updated institutions (updated but not created in the range)
          updated_institutions = Decidim::Volunteering::Institutions::Institution
                                   .where(organization: organization)
                                   .where(updated_at: start_date..end_date)
                                   .where.not(created_at: start_date..end_date)
                                   .where.not(status: ["draft", "deleted"])
                                   .order(updated_at: :desc)

          {
            new_offers: new_offers.to_a,
            updated_offers: updated_offers.to_a,
            new_institutions: new_institutions.to_a,
            updated_institutions: updated_institutions.to_a
          }
        end

        def summary_data_empty?(summary_data)
          summary_data[:new_offers].empty? &&
            summary_data[:updated_offers].empty? &&
            summary_data[:new_institutions].empty? &&
            summary_data[:updated_institutions].empty?
        end

        def with_locale(user)
          I18n.with_locale(user.locale.presence || user.organization.default_locale) do
            yield
          end
        end
      end
    end
  end
end
