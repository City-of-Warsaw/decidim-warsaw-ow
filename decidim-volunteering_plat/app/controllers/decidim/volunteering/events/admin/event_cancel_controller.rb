# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        class EventCancelController < ApplicationController

          def update
            @event = Decidim::Volunteering::Event.find(params[:event_id])
            enforce_permission_to(:update, :volunteering_events, event: @event)
            CancelEvent.call(@event, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("events.update.success", scope: "decidim.admin")
                redirect_to events_path
              end
              on(:invalid) do
                flash[:alert] = I18n.t("events.update.error", scope: "decidim.admin")
                redirect_to events_path
              end
            end
          end
        end
      end
    end
  end
end
