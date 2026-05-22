# frozen_string_literal

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferEventsController < ApplicationController
          include FilterResource
          include FilterableResource
          include Decidim::Admin::Filterable
          include Decidim::VolunteeringPlat::Paginable
          include Decidim::Volunteering::Offers::Admin::OfferEventsFilterable
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          helper Decidim::VolunteeringPlat::TagsHelper

          layout "decidim/admin/offers/offer"

          helper Decidim::Volunteering::Offers::Admin::ApplicationHelper
          helper Decidim::VolunteeringPlat::DateHelper

          helper_method :applied_filter?, :status_filter_values, :offer_event_registrations_count, :blocks_filter_values,
                        :application_status_options, :query, :position_filter_values, :tag_filter_values,
                        :task_team_filter_values, :application_status_class, :offer, :blank_event_block

          before_action :set_offer
          before_action :set_offer_event, only: [:show, :edit, :update, :destroy, :close_registration, :send_message_to_all_registrations]
          before_action :check_event_editable, only: [:edit, :update]
          before_action :check_offer_modifiable, only: [:new, :create, :edit, :update, :destroy, :close_registration, :send_message_to_all_registrations]
          before_action :set_breadcrumbs

          def index
            enforce_permission_to(:manage, :offer_events, offer: @offer)
            @offer_events = paginate(filtered_collection)

            respond_to do |format|
              format.html
              format.json { render json: @offer_events }
            end
          end

          def show
            enforce_permission_to(:manage, :offer_events, offer: @offer)
            @blocks = @offer_event.offer_event_blocks.includes(:offer_event_block_registrations)
          end

          def new
            enforce_permission_to(:manage, :offer_events, offer: @offer)
            @form = form(Decidim::Volunteering::Offers::Admin::OfferEventForm).instance
            @form.blocks_attributes = []
          end

          def create
            enforce_permission_to(:manage, :offer_events, offer: @offer)

            @form = form(Decidim::Volunteering::Offers::Admin::OfferEventForm).from_params(params)

            Decidim::Volunteering::Offers::Admin::CreateOfferEvent.call(@form, @offer, current_user) do
              on(:ok) do |_offer_event|
                flash[:notice] = I18n.t("offer_events.create.success", scope: "decidim.volunteering.offers.admin")
                redirect_to decidim_admin_volunteering_offers.offer_offer_events_path(@offer)
              end

              on(:invalid) do
                Rails.logger.debug { "CreateOfferEvent failed with form errors: #{@form.errors.full_messages}" }

                flash.now[:alert] = I18n.t("offer_events.create.error", scope: "decidim.volunteering.offers.admin")
                render :new
              end
            end
          end

          def edit
            enforce_permission_to(:manage, :offer_events, offer: @offer)
            unless check_event_editable
              flash[:alert] = I18n.t("offer_events.edit.not_editable", scope: "decidim.volunteering.offers.admin")
              redirect_to decidim_admin_volunteering_offers.offer_offer_events_path(@offer)
              return
            end
            @form = form(Decidim::Volunteering::Offers::Admin::OfferEventForm).from_model(@offer_event)
            @form.has_blocks = @offer_event.has_blocks? if offer_event_registrations_count.positive?
          end

          def update
            enforce_permission_to(:manage, :offer_events, offer: @offer)

            @form = form(Decidim::Volunteering::Offers::Admin::OfferEventForm).from_params(params)
            @form.has_blocks = @offer_event.has_blocks? if offer_event_registrations_count.positive?

            Decidim::Volunteering::Offers::Admin::UpdateOfferEvent.call(@form, @offer_event, current_user) do
              on(:ok) do |_offer_event|
                flash[:notice] = I18n.t("offer_events.update.success", scope: "decidim.volunteering.offers.admin")

                redirect_to decidim_admin_volunteering_offers.offer_offer_events_path(@offer_event.offer)
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("offer_events.update.error", scope: "decidim.volunteering.offers.admin")
                render :edit
              end
            end
          end

          def destroy
            enforce_permission_to(:manage, :offer_events, offer: @offer)
            Decidim::Volunteering::Offers::Admin::DestroyOfferEvent.call(@offer_event, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("offer_events.destroy.success", scope: "decidim.volunteering.offers.admin")
              end

              on(:finished_event) do
                flash[:alert] = I18n.t("offer_events.destroy.cannot_delete_finished", scope: "decidim.volunteering.offers.admin")
              end

              on(:has_work_cards) do
                flash[:alert] = I18n.t("offer_events.destroy.cannot_delete_with_work_cards", scope: "decidim.volunteering.offers.admin")
              end

              on(:invalid) do
                flash[:alert] = I18n.t("offer_events.destroy.error", scope: "decidim.volunteering.offers.admin")
              end
            end
            redirect_to decidim_admin_volunteering_offers.offer_offer_events_path(@offer_event.offer)
          end

          def close_registration
            enforce_permission_to(:manage, :offer_events, offer: @offer)
            Decidim::Volunteering::Offers::Admin::CloseOfferEventRegistration.call(@offer_event, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("offer_events.close_registration.success", scope: "decidim.volunteering.offers.admin")
              end

              on(:invalid) do |error_message|
                flash[:alert] = (error_message.presence || I18n.t("offer_events.close_registration.error", scope: "decidim.volunteering.offers.admin"))
              end
            end
            redirect_to decidim_admin_volunteering_offers.offer_offer_events_path(@offer_event.offer)
          end

          def blank_event_block
            @blank_even_block ||= Decidim::Volunteering::Offers::Admin::OfferEventBlockForm.new
          end

          def send_message_to_all_registrations
            # Use @offer_event.offer if @offer is nil (in case offer_id param is missing)
            offer = @offer || @offer_event.offer
            enforce_permission_to(:manage, :offer_events, offer: offer)

            GetEventRegistrationRecipients.call(@offer_event) do
              on(:ok) do |unique_user_ids|
                redirect_to new_offer_message_path(offer,
                                                   recipient_ids: unique_user_ids.join(','),
                                                   return_to: offer_offer_event_path(offer, @offer_event),
                                                   scope: 'offer_event',
                                                   scope_id: @offer_event.id)
              end

              on(:no_registrations) do
                flash[:alert] = t("offer_events.send_message.no_registrations",
                                  scope: "decidim.volunteering.offers.admin")
                redirect_to offer_offer_event_path(offer, @offer_event)
              end
            end
          end

          private

          def set_offer
            @offer = Decidim::Volunteering::Offer.find(params[:offer_id])
          end

          def set_offer_event
            @offer_event = @offer.offer_events.includes(:user_defined_blocks, :virtual_blocks).find(params[:id])
          end

          def check_event_editable
            true unless @offer_event.status_finished?
          end

          def allows_signup_end_edit?
            # Check if this is only editing the registration end date
            return false unless params[:action] == "update"
            return false unless params[:offer_event].present?

            # Check if only registration_end_date is being changed
            changed_params = params[:offer_event].keys
            allowed_changes = ["registration_end_date"]

            (changed_params - allowed_changes).empty?
          end

          def status_label_class(status)
            case status
            when "upcoming"
              "primary"
            when "in_progress"
              "success"
            when "finished"
              "secondary"
            else
              "secondary"
            end
          end

          def application_status_options
            [
              [I18n.t("user_applications.statuses.accepted", scope: "decidim.volunteering.offers"), "accepted"],
              [I18n.t("user_applications.statuses.in_recruitment", scope: "decidim.volunteering.offers"), "in_recruitment"]
            ]
          end

          def application_status_class(status)
            case status
            when "accepted"
              "success"
            when "in_recruitment"
              "primary"
            when "awaiting"
              "warning"
            when "rejected"
              "alert"
            when "resignation"
              "secondary"
            else
              "secondary"
            end
          end

          def set_breadcrumbs
            return unless params[:id].present?

            controller_breadcrumb_items << {
              label: translated_attribute(@offer_event.title),
              url: decidim_admin_volunteering_offers.offer_offer_event_path(@offer),
              active: true
            }
          end

          def offer_event_registrations_count
            return 0 unless @offer_event

            @offer_event_registrations_count ||= @offer_event&.registrations.count
          end
        end
      end
    end
  end
end
