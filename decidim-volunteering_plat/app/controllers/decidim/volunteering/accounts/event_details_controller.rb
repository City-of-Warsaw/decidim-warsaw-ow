# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      class EventDetailsController < ApplicationController
        include FilterResource
        include FilterableResource
        helper Decidim::Volunteering::Accounts::SidebarHelper

        helper_method :offer_event, :application, :available_blocks, :user_registrations, 
                      :virtual_block_registration, :user_registered_block_ids, :current_user_can_register?,
                      :organizer_praise_available?, :withdraw_organizer_praise_available?, :has_virtual_blocks_only?,
                      :user_has_registration_in_event?, :allows_multiple_registrations?, :selected_block_id

        def show
          @title ||= t("page_title", scope: "decidim.volunteering.offers.user_applications")
          enforce_permission_to(:enter, :user_applications)
          
          # Verify user can access this event
          unless event_accessible_to_user?
            flash[:alert] = t("event_details.access_denied", scope: "decidim.volunteering.offers.user_applications")
            redirect_to available_events_individual_user_applications_path(application_id: application.id)
            return
          end
        end

        private

        def application
          return nil unless params[:application_id]
          
          @application ||= Decidim::Volunteering::Offers::OfferApplication.find_by(id: params[:application_id])
        end

        def offer_event
          return nil unless params[:event_id]
          
          @offer_event ||= Decidim::Volunteering::Offers::OfferEvent.find_by(id: params[:event_id])
        end

        def event_accessible_to_user?
          return false unless offer_event && application
          return false unless application.user == current_user
          return false unless offer_event.offer == application.offer
          
          # Check if event allows this application status
          return false unless offer_event.allows_application_status?(application.application_status)
          
          true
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

        def virtual_block_registration
          @virtual_block_registration ||= if available_blocks.any? && available_blocks.all?(&:virtual_block?)
            user_registrations.joins(:offer_event_block)
              .where(decidim_volunteering_offer_event_blocks: { virtual_block: true })
              .first
          end
        end

        def user_registered_block_ids
          @user_registered_block_ids ||= user_registrations.pluck(:decidim_volunteering_offer_event_block_id)
        end

        def current_user_can_register?
          return false unless current_user
          return false unless application
          
          available_blocks.any? do |block|
            block.can_register?(current_user)
          end
        end

        def organizer_praise_available?
          return false unless application
          application.application_status == "accepted" && application.offer.organizer_praises.where(user: current_user).blank?
        end

        def withdraw_organizer_praise_available?
          return false unless application
          application.application_status == "accepted" && application.offer.organizer_praises.where(user: current_user).present?
        end

        def has_virtual_blocks_only?
          available_blocks.any? && available_blocks.all?(&:virtual_block?)
        end

        def user_has_registration_in_event?
          return false unless offer_event && current_user
          offer_event.user_registered?(current_user)
        end

        def allows_multiple_registrations?
          return false unless offer_event
          offer_event.allows_multiple_block_registrations?
        end

        def selected_block_id
          # This controller is for viewing all available blocks (registration view)
          # So we don't filter by block_id - return nil to show all blocks
          nil
        end
      end
    end
  end
end
