# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class RegistrationsController < ApplicationController
        include Decidim::Forms::Concerns::HasQuestionnaire
        include Decidim::VolunteeringPlat::TagsHelper

        helper VolunteeringPlat::TagsHelper

        attr_reader :event

        helper_method :event

        def new
          enforce_permission_to(:enter_registration, :event, event:, current_user:)
          @form = form(EventRegistrationForm).instance(event:)
          @form.populate(event)
          render :new
        end

        def create
          enforce_permission_to(:register, :event, event:, current_user:)
          @form = form(EventRegistrationForm).from_params(params, session_token:, event:)
          @form.recipients = event.recipients
          save_form(@form)
        end

        def destroy; end

        def scope
          "decidim.volunteering.events.registration_form"
        end

        private

        def event
          @event ||= Decidim::Volunteering::Event.find(params[:event_id])
        end

        def questionnaire_for
          event
        end

        def save_form(event_form)
          CreateEventApplication.call(event_form, event) do
            on(:ok) do
              redirect_to event_registration_confirmation_path(event)
            end

            on(:invalid) do
              flash.now[:alert] = I18n.t("registration.error", scope:)
              render :new
            end
          end
        end
      end
    end
  end
end
