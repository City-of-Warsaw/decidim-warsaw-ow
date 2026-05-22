# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class RegistrationConfirmationsController < ApplicationController
        helper_method :scope

        def show
          redirect_to event_path(params[:event_id]) unless event_application
        end

        private

        def scope
          "decidim.volunteering.events.registration_confirmation"
        end

        def event_application
          @event_application ||= Decidim::Volunteering::Events::EventApplication.find_by(event: params[:event_id], user: current_user)
        end
      end
    end
  end
end
