# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      class UserCalendarController < ApplicationController
        helper Decidim::Volunteering::Accounts::SidebarHelper

        helper_method :allows_multiple_registrations?, :user_has_registration_in_event?, :application, :available_blocks,
                      :has_virtual_blocks_only?, :offer_event, :user_registrations, :user_registered_block_ids, :selected_block_id

        before_action :application

        def show
          enforce_permission_to(:enter, :calendar, application:)
          @calendar_events = Decidim::Volunteering::Accounts::UserCalendarEventsQuery.new(application).query
        end

        def show_event_detail
          enforce_permission_to(:enter, :calendar, application:, offer_event:, event_block:)
          
          # For events with blocks, require block_id parameter
          if offer_event.has_blocks? && !has_virtual_blocks_only?
            unless selected_block_id.present?
              flash[:alert] = t("event_details.block_id_required", scope: "decidim.volunteering.offers.user_applications")
              redirect_to individual_user_calendar_path(application_id: application.id) and return
            end
            
            # Verify that the user is registered for the selected block
            unless user_registered_block_ids.include?(selected_block_id)
              flash[:alert] = t("event_details.not_registered_for_block", scope: "decidim.volunteering.offers.user_applications")
              redirect_to individual_user_calendar_path(application_id: application.id) and return
            end
          end
        end

        def withdraw
          enforce_permission_to(:withdraw, :offer_event_block, offer_event_block: event_block, application:, offer_event_id: params[:event_id] || event_block.decidim_volunteering_offer_event_id)

          Decidim::Volunteering::Accounts::WithdrawFromEventBlock.call(event_block, application, current_user) do
            on(:ok) do
              flash[:notice] = t("event_details.withdrawal_success", scope: "decidim.volunteering.offers.user_applications")
              redirect_to individual_user_calendar_path(application_id: application.id)
            end

            on(:invalid) do |error_message|
              Rails.logger.debug "Registration failed: #{error_message}"
              error_key = determine_error_key(error_message)
              flash.now[:alert] = t(error_key, scope: "decidim.volunteering.offers.user_applications")
              redirect_to individual_user_calendar_path(application_id: application.id)
            end
          end
        end

        private

        def application
          return nil unless params[:application_id]
          app = Decidim::Volunteering::Offers::OfferApplication.find_by(
            id: params[:application_id],
            decidim_user_id: current_user.id
          )
          @application ||= app
        end

        def allows_multiple_registrations?
          return false unless offer_event

          offer_event.allows_multiple_block_registrations?
        end

        def available_blocks
          @available_blocks ||= if offer_event.has_blocks?
                                  # Events with blocks enabled - show user defined blocks
                                  offer_event.user_defined_blocks
                                else
                                  # Events without blocks - show virtual blocks
                                  offer_event.virtual_blocks
                                end
        end
        def event_block
          @event_block ||= Decidim::Volunteering::Offers::OfferEventBlock.find_by(id: params[:id])
        end

        def has_virtual_blocks_only?
          available_blocks.any? && available_blocks.all?(&:virtual_block?)
        end

        def offer_event
          @offer_event ||= Decidim::Volunteering::Offers::OfferEvent.find_by(id: params[:id])
        end

        def user_registrations
          @user_registrations ||= Decidim::Volunteering::Offers::OfferEventBlockRegistration
                                    .joins(:offer_application)
                                    .where(
                                      decidim_volunteering_offer_application_id: application.id,
                                      offer_event_block: available_blocks,
                                      withdrawal_at: nil
                                    )
                                    .includes(:offer_event_block)
        end

        def user_registered_block_ids
          @user_registered_block_ids ||= begin
            # Get all user's registrations for this event (not filtered by available_blocks)
            Decidim::Volunteering::Offers::OfferEventBlockRegistration
              .joins(:offer_application)
              .joins(:offer_event_block)
              .where(
                decidim_volunteering_offer_application_id: application.id,
                decidim_volunteering_offer_event_blocks: { decidim_volunteering_offer_event_id: offer_event.id },
                withdrawal_at: nil
              )
              .pluck(:decidim_volunteering_offer_event_block_id)
          end
        end

        def user_has_registration_in_event?
          return false unless offer_event && current_user
          offer_event.user_registered?(current_user)
        end

        def selected_block_id
          @selected_block_id ||= params[:block_id]&.to_i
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
