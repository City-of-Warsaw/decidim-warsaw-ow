# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      class EventRegistrationsController < ApplicationController
        include FilterResource
        include FilterableResource

        before_action :set_event_block, only: [:create, :destroy, :withdraw]

        def create
          enforce_permission_to(:register, :offer_event_block, offer_event_block: @event_block, application:, offer_event_id: params[:event_id] || @event_block.decidim_volunteering_offer_event_id)

          Decidim::Volunteering::Accounts::RegisterForEventBlock.call(@event_block, application, current_user) do
            on(:ok) do
              # Different message for virtual blocks (events without blocks)
              message_key = @event_block.virtual_block? ? "event_details.registration_success_event" : "event_details.registration_success"
              flash[:notice] = t(message_key, scope: "decidim.volunteering.offers.user_applications")
              redirect_to event_details_individual_user_applications_path(application, @event_block.offer_event)
            end

            on(:invalid) do |error_message|
              Rails.logger.debug "Registration failed: #{error_message}"
              error_key = determine_error_key(error_message)
              flash.now[:alert] = t(error_key, scope: "decidim.volunteering.offers.user_applications")
              redirect_to event_details_individual_user_applications_path(application, @event_block.offer_event)
            end
          end
        end

        def withdraw
          enforce_permission_to(:withdraw, :offer_event_block, offer_event_block: @event_block, application:, offer_event_id: params[:event_id] || @event_block.decidim_volunteering_offer_event_id)

          Decidim::Volunteering::Accounts::WithdrawFromEventBlock.call(@event_block, application, current_user) do
            on(:ok) do
              # Different message for virtual blocks (events without blocks)
              message_key = @event_block.virtual_block? ? "event_details.withdrawal_success_event" : "event_details.withdrawal_success"
              flash[:notice] = t(message_key, scope: "decidim.volunteering.offers.user_applications")
              
              # If coming from calendar, redirect back to calendar
              if params[:return_to] == 'calendar'
                redirect_to individual_user_calendar_path(application_id: application.id)
              else
                # Otherwise, redirect back to event details so user can register for another block
                redirect_to event_details_individual_user_applications_path(application_id: application.id, event_id: @event_block.offer_event.id)
              end
            end

            on(:invalid) do |error_message|
              Rails.logger.debug "Withdrawal failed: #{error_message}"
              error_key = determine_error_key(error_message)
              flash.now[:alert] = t(error_key, scope: "decidim.volunteering.offers.user_applications")
              
              # Same logic for error case
              if params[:return_to] == 'calendar'
                redirect_to individual_user_calendar_path(application_id: application.id)
              else
                redirect_to event_details_individual_user_applications_path(application_id: application.id, event_id: @event_block.offer_event.id)
              end
            end
          end
        end

        private

        def set_event_block
          block_id = block_id_from_request
          @event_block = Decidim::Volunteering::Offers::OfferEventBlock.find_by(id: block_id)
        end

        def application
          app_id = params[:application_id] || (request.body.read.tap { |body| request.body.rewind }.present? ? JSON.parse(request.body.read).dig('application_id') : nil)
          @application ||= Decidim::Volunteering::Offers::OfferApplication.find_by(id: app_id)
        end

        def block_id_from_request
          # Try to get block_id from different sources
          return params[:block_id] if params[:block_id].present?
          return params[:id] if params[:id].present?

          # Try from request body for POST requests
          if request.post? && request.body.present?
            begin
              body = request.body.read
              request.body.rewind
              parsed_body = JSON.parse(body)
              return parsed_body['block_id']
            rescue JSON::ParserError
              # Ignore JSON parsing errors
            end
          end

          nil
        end

        def determine_error_key(error_message)
          case error_message
          when /already registered/i
            "event_details.already_registered"
          when /capacity/i
            "event_details.capacity_full"
          when /not registered/i
            "event_details.not_registered"
          when /already withdrawn/i
            "event_details.already_withdrawn"
          when /already started/i, /rozpoczął/i
            "event_details.event_block_already_started"
          when /access/i, /unauthorized/i
            "event_details.access_denied"
          else
            "event_details.unknown_error"
          end
        end
      end
    end
  end
end
