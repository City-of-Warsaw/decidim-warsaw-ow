# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferEventRegistrationsController < ApplicationController
          include FilterResource
          include FilterableResource
          include Decidim::Admin::Filterable
          include Decidim::VolunteeringPlat::Paginable
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          helper Decidim::VolunteeringPlat::DataFormattingHelper
          helper_method :application_status_class, :offer_event_block, :offer

          before_action :offer
          before_action :set_offer_event
          before_action :offer_event_block, only: [:block_registrations, :export_block_registrations, :send_message_to_all_in_block, :send_message_to_selected_in_block]
          before_action :check_offer_modifiable, only: [
            :send_message_to_selected, :send_message_to_all,
            :send_message_to_selected_in_block, :send_message_to_all_in_block
          ]

          layout "decidim/admin/offers/offer"

          def index
            @registrations = paginate(filtered_registrations)
            
            respond_to do |format|
              format.html
            end
          end

          def block_registrations
            @registrations = paginate(block_filtered_registrations)
            
            respond_to do |format|
              format.html { render :index }
            end
          end

          def export_registrations
            enforce_permission_to(:manage, :offer_events, offer: @offer)
            
            form = ExportEventRegistrationsForm.from_params(
              export_type: params[:export_type],
              format: params[:format]&.downcase,
              selected_ids: params[:selected_ids]
            )

            ExportEventRegistrations.call(@offer_event, form) do
              on(:ok) do |export_data|
                send_data export_data[:content],
                          filename: export_data[:filename],
                          type: export_data[:content_type],
                          disposition: 'attachment'
              end

              on(:no_data) do
                flash[:alert] = t("no_data", scope: "decidim.volunteering.event_registrations.export")
                redirect_back(fallback_location: registrations_offer_offer_event_path(offer.id, @offer_event.id))
              end

              on(:error) do
                flash[:alert] = t("error", scope: "decidim.volunteering.event_registrations.export")
                redirect_back(fallback_location: registrations_offer_offer_event_path(offer.id, @offer_event.id))
              end

              on(:invalid) do
                flash[:alert] = t("invalid", scope: "decidim.volunteering.event_registrations.export")
                redirect_back(fallback_location: registrations_offer_offer_event_path(offer.id, @offer_event.id))
              end
            end
          end

          def export_block_registrations
            enforce_permission_to(:manage, :offer_events, offer: @offer)
            
            form = ExportEventRegistrationsForm.from_params(
              export_type: params[:export_type],
              format: params[:format]&.downcase,
              selected_ids: params[:selected_ids]
            )

            ExportEventBlockRegistrations.call(@offer_event_block, form) do
              on(:ok) do |export_data|
                send_data export_data[:content],
                          filename: export_data[:filename],
                          type: export_data[:content_type],
                          disposition: 'attachment'
              end

              on(:no_data) do
                flash[:alert] = t("no_data", scope: "decidim.volunteering.event_registrations.export")
                redirect_back(fallback_location: registrations_offer_offer_event_block_path(offer.id, @offer_event.id, offer_event_block.id))
              end

              on(:error) do
                flash[:alert] = t("error", scope: "decidim.volunteering.event_registrations.export")
                redirect_back(fallback_location: registrations_offer_offer_event_block_path(offer.id, @offer_event.id, offer_event_block.id))
              end

              on(:invalid) do
                flash[:alert] = t("invalid", scope: "decidim.volunteering.event_registrations.export")
                redirect_back(fallback_location: registrations_offer_offer_event_block_path(offer.id, @offer_event.id, offer_event_block.id))
              end
            end
          end

          def send_message_to_selected
            recipient_ids = params[:recipient_ids]
            if recipient_ids.present?
              redirect_to new_offer_message_path(@offer,
                recipient_ids: recipient_ids,
                return_to: request.referer,
                scope: 'offer_event',
                scope_id: @offer_event.id)
            else
              flash[:alert] = t("offer_event_registrations.send_message.no_recipients_selected",
                scope: "decidim.volunteering.offers.admin")
              redirect_back(fallback_location: registrations_offer_offer_event_path(offer.id, @offer_event.id))
            end
          end

          def send_message_to_all
            # Deduplicate user IDs to avoid sending duplicate messages
            recipient_ids = filtered_registrations.map { |reg| reg.offer_application.user.id }.uniq.join(',')
            redirect_to new_offer_message_path(@offer,
              recipient_ids: recipient_ids,
              return_to: request.referer,
              scope: 'offer_event',
              scope_id: @offer_event.id)
          end

          def send_message_to_selected_in_block
            recipient_ids = params[:recipient_ids]
            if recipient_ids.present?
              redirect_to new_offer_message_path(@offer,
                recipient_ids: recipient_ids,
                return_to: request.referer,
                scope: 'offer_event',
                scope_id: @offer_event.id)
            else
              flash[:alert] = t("offer_event_registrations.send_message.no_recipients_selected",
                scope: "decidim.volunteering.offers.admin")
              redirect_back(fallback_location: registrations_offer_offer_event_block_path(offer.id, @offer_event.id, offer_event_block.id))
            end
          end

          def send_message_to_all_in_block
            recipient_ids = block_filtered_registrations.map { |reg| reg.offer_application.user.id }.join(',')
            redirect_to new_offer_message_path(@offer,
              recipient_ids: recipient_ids,
              return_to: request.referer,
              scope: 'offer_event',
              scope_id: @offer_event.id)
          end

          private

          def offer
            @offer ||= Decidim::Volunteering::Offer.find(params[:offer_id])
          end

          def set_offer_event
            @offer_event = if params[:offer_event_id].present?
              # For block routes: /offers/:offer_id/offer_events/:offer_event_id/blocks/:id/...
              @offer.offer_events.find(params[:offer_event_id])
            else
              # For event routes: /offers/:offer_id/offer_events/:id/...
              @offer.offer_events.find(params[:id])
            end
          end

          def offer_event_block
            @offer_event_block ||= if params[:offer_event_id].present? && params[:id].present?
              # For block routes: /offers/:offer_id/offer_events/:offer_event_id/blocks/:id/...
              @offer_event.offer_event_blocks.find(params[:id])
            else
              # For event routes, there's no block
              nil
            end
          end

          def filtered_registrations
            # Fetch all registrations and deduplicate in Ruby by offer_application_id
            @filtered_registrations ||= begin
              registrations = @offer_event.registrations
                              .includes(
                                offer_application: [:user, :offer_tags, :positions],
                                offer_event_block: []
                              )
                              .joins(:offer_application)
                              .order(:registered_at)
              
              # Deduplicate by offer_application_id so each user appears only once
              deduplicated = registrations.group_by(&:decidim_volunteering_offer_application_id).values.map(&:first)
              
              # Convert Array to Kaminari::PaginatableArray for pagination support
              Kaminari.paginate_array(deduplicated)
            end
          end

          def block_filtered_registrations
            @offer_event_block.offer_event_block_registrations
                              .includes(offer_application: [:user, :offer_tags, :positions])
                              .joins(:offer_application)
                              .where(withdrawal_at: nil)
                              .order(:registered_at)
          end

          def application_status_class(status)
            case status
            when 'accepted'
              'success'
            when 'in_recruitment'
              'primary'
            when 'awaiting'
              'warning'
            when 'rejected'
              'alert'
            when 'resignation'
              'secondary'
            else
              'secondary'
            end
          end
        end
      end
    end
  end
end
