# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Helper methods for the sidebar menu in user account views
      module SidebarHelper
        def application
          @application ||= Decidim::Volunteering::Offers::OfferApplication.find(params[:application_id])
        end

        def available_events_visible?
          application&.user && application.offer.calendars_enabled? && %w(accepted in_recruitment).member?(application.application_status)
        end

        def available_events_count
          return 0 unless application&.user
          Decidim::Volunteering::Accounts::AvailableEventsQuery.new(application).query.count
        end

        def calendar_visible?
          application&.user && application.offer.calendars_enabled?
        end

        def calendar_events_count
          return 0 unless application&.user
          Decidim::Volunteering::Accounts::UserCalendarEventsQuery.new(application).query.count
        end

        def documents_visible?
          return false unless application&.user && (%w(accepted resignation rejected).member?(application.application_status) || application&.completed?)

          Decidim::Volunteering::Accounts::DocumentsAggregatorService.new(application, current_user).call.count.positive?
        end

        def messages_visible?
          application&.user && !%w(rejected).member?(application.application_status)
        end

        def surveys_visible?
          return false unless application&.user && %w(accepted).member?(application.application_status)

          Decidim::Volunteering::Accounts::AvailableUserSurveysQuery.for(application).count.positive?
        end

        def positions_visible?
          return false unless application&.user && (%w(accepted resignation).member?(application.application_status) || application&.completed?)

          application.positions.any?
        end

        def task_teams_visible?
          return false unless application&.user && (%w(accepted resignation).member?(application.application_status) || application&.completed?)

          current_user.task_teams_for(application.offer).count.positive?
        end

        def withdraw_organizer_praise_available?
          return false unless application

          application.application_status == "accepted" && application.offer.organizer_praises.where(user: current_user).present?
        end

        def unread_messages_count
          return 0 unless application&.user

          # Try to get current_user from controller context
          user = respond_to?(:current_user) ? current_user : application.user
          org = respond_to?(:current_organization) ? current_organization : application.organization

          messages_query = Decidim::Volunteering::Accounts::UserMessagesQuery.new(
            current_user: user,
            current_organization: org,
            offer: application.offer
          )
          messages_query.unread_messages_count
        end
      end
    end
  end
end
