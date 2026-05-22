# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class UserEventsController < ApplicationController
        include EventHelper
        include Decidim::Volunteering::Events::UserEventsNavigationHelper

        helper EventHelper
        helper_method :event_applications, :active_count, :archived_count, :unread_user_messages_count

        def active
          enforce_permission_to(:enter_user_events, :event)
          @title = t("title", scope: "decidim.volunteering.events.user_events")
          @applications = event_applications.select { |application| application.event.event_status == "active" }
        end

        def archived
          enforce_permission_to(:enter_user_events, :event)
          @title = t("title", scope: "decidim.volunteering.events.user_events")
          @applications = event_applications.reject { |application| application.event.event_status == "active" }
        end

        def resignation
          enforce_permission_to(:withdraw, :event, application:)

          Decidim::Volunteering::Events::DeleteEventApplication.call(application, current_user) do
            on(:ok) do
              flash[:notice] = I18n.t("events.applications.resignation.success", scope: "decidim.admin")
              redirect_to active_user_events_path
            end
            on(:has_items) do
              flash[:notice] = I18n.t("events.applications.resignation.error", scope: "decidim.admin")
              redirect_to active_user_events_path
            end
          end
        end

        private

        def application
          @application ||= Decidim::Volunteering::Events::EventApplication.find(params[:id])
        end
      end
    end
  end
end
