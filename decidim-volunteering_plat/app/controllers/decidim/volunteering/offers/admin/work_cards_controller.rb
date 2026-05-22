# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class WorkCardsController < ApplicationController
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::Volunteering::Offers::Admin::OfferWorkCardsFilterable
          include Paginable
          include Decidim::Volunteering::WorkCardsHelper
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          layout "decidim/admin/offers/offer"

          helper_method :total_hours, :positions_options, :task_teams_options, :blank_work_card_entry, :tabs_id_for_work_card_entry, :positions_for_work_card,
                        :task_teams_for_work_card, :check_if_leader, :has_offer_events?, :format_work_hours

          before_action :set_breadcrumbs, only: [:edit, :update, :show]
          before_action :check_offer_modifiable, only: [:new, :create, :edit, :update, :destroy, :destroy_new]

          def index
            enforce_permission_to(:manage, :offer_work_cards, offer:)
            @work_cards = filtered_collection
          end

          def new
            enforce_permission_to(:manage, :offer_work_cards, offer:)
          end

          def edit
            enforce_permission_to(:manage, :offer_work_cards, offer:)
            @work_card = WorkCard.find(params[:id])
            @form = form(Decidim::Volunteering::Offers::Admin::WorkCardForm).from_model(@work_card)
          end

          def show
            enforce_permission_to(:manage, :offer_work_cards, offer:)
            @work_card = WorkCard.find(params[:id])

            # Handle PDF download
            download_pdf if params[:format] == 'pdf'
          end

          def create
            enforce_permission_to(:manage, :offer_work_cards, offer:)
            @user = Decidim::User.find(params[:user_id])
            @application = Decidim::Volunteering::Offers::OfferApplication.find_by(decidim_user_id: @user.id, decidim_volunteering_offer_id: offer.id)
            @offer_events = Decidim::Volunteering::Offers::OfferEventBlockRegistration
                            .joins(:offer_application)
                            .joins(offer_event_block: { offer_event: :offer })
                            .where(decidim_volunteering_offer_applications: { decidim_user_id: @user.id })
                            .where(decidim_volunteering_offers: { id: @application.offer.id })
                            .where(withdrawal_at: nil) # Only active registrations
                            .where("decidim_volunteering_offer_event_blocks.start_at <= :current_time AND decidim_volunteering_offer_event_blocks.end_at <= :current_time ", current_time: Time.zone.now)
                            .includes(offer_event_block: { offer_event: :offer })

            Decidim::Volunteering::Offers::Admin::CreateWorkCard.call(offer, @user, current_user, @offer_events) do |result|
              on(:ok) do
                flash[:notice] = I18n.t("work_cards.create.success", scope: "decidim.volunteering.admin")
                redirect_to edit_offer_work_card_path(offer_id: offer.id, id: @work_card.id)
              end

              on(:invalid) do
                flash[:alert] = I18n.t("work_cards.create.error", scope: "decidim.volunteering.admin")
                redirect_to offer_work_cards_path(offer_id: offer.id)
              end

              on(:exists) do
                flash[:alert] = I18n.t("work_cards.create.exists", scope: "decidim.volunteering.admin")
                redirect_to offer_work_cards_path(offer_id: offer.id)
              end
            end
          end

          def update
            enforce_permission_to(:manage, :offer_work_cards, offer:)
            @work_card = WorkCard.find(params[:id])
            @form = form(Decidim::Volunteering::Offers::Admin::WorkCardForm).from_params(params)

            Decidim::Volunteering::Offers::Admin::UpdateWorkCard.call(@work_card, @form, params[:status]) do
              on(:ok) do
                flash[:notice] = I18n.t("work_cards.update.success", scope: "decidim.volunteering.admin")
                redirect_to offer_work_cards_path(offer_id: @work_card.offer.id)
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("work_cards.update.error", scope: "decidim.volunteering.admin")
                render :edit
              end
            end
          end

          def destroy
            enforce_permission_to(:manage, :offer_work_cards, offer:)
            @work_card = WorkCard.find(params[:id])
            Decidim::Volunteering::Offers::Admin::DestroyWorkCard.call(@work_card) do
              on(:ok) do
                flash[:notice] = I18n.t("work_cards.delete.success", scope: "decidim.volunteering.admin")
                redirect_to offer_work_cards_path(offer_id: @work_card.offer.id)
              end
            end
          end

          def destroy_new
            enforce_permission_to(:manage, :offer_work_cards, offer:)
            @work_card = WorkCard.find(params[:id])
            @user = Decidim::User.find(params[:user_id])
            @application = Decidim::Volunteering::Offers::OfferApplication.find_by(decidim_user_id: @user.id, decidim_volunteering_offer_id: offer.id)
            @offer_events = Decidim::Volunteering::Offers::OfferEventBlockRegistration
                            .joins(:offer_application)
                            .joins(offer_event_block: { offer_event: :offer })
                            .where(decidim_volunteering_offer_applications: { decidim_user_id: @user.id })
                            .where(decidim_volunteering_offers: { id: @application.offer.id })
                            .where(withdrawal_at: nil) # Only active registrations
                            .where("decidim_volunteering_offer_event_blocks.start_at <= :current_time AND decidim_volunteering_offer_event_blocks.end_at <= :current_time ", current_time: Time.zone.now)
                            .includes(offer_event_block: { offer_event: :offer })
            Decidim::Volunteering::Offers::Admin::DestroyAndCreateWorkCard.call(@work_card, @user, offer, current_user, @offer_events) do
              on(:ok) do
                flash[:notice] = I18n.t("work_cards.delete.success", scope: "decidim.volunteering.admin")
                redirect_to edit_offer_work_card_path(offer_id: offer.id, id: @new_work_card.id)
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("work_cards.delete.error", scope: "decidim.volunteering.admin")
                redirect_to offer_work_cards_path(offer_id: offer.id)
              end

              on(:exists) do
                flash.now[:alert] = I18n.t("work_cards.delete.exists", scope: "decidim.volunteering.admin")
                redirect_to offer_work_cards_path(offer_id: offer.id)
              end
            end
          end

          private

          def base_query
            collection
          end

          def collection
            @collection ||= Decidim::Volunteering::Offers::Admin::WorkCardsQuery.new(offer, filter_params).query
          end

          def filter_params
            params[:q] || {}
          end

          def default_filter_params
            {
              search: nil
            }
          end

          def blank_work_card_entry
            @blank_work_card_entry ||= Decidim::Volunteering::Offers::Admin::WorkCardEntryForm.new
          end

          def tabs_id_for_work_card_entry(work_card_entry)
            "offer_work_card_entry_#{work_card_entry.to_param}"
          end

          def positions_options
            Decidim::Volunteering::Position.where(decidim_volunteering_offer_id: offer.id).map do |position|
              [translated_attribute(position.title), position.id]
            end
          end

          def task_teams_options
            Decidim::Volunteering::Offers::OfferTaskTeam.where(decidim_volunteering_offer_id: offer.id).map do |task_team|
              [task_team.name, task_team.id]
            end
          end

          def positions_for_work_card(work_card)
            application = Decidim::Volunteering::Offers::OfferApplication.find_by(
              decidim_user_id: work_card.user.id,
              decidim_volunteering_offer_id: work_card.offer.id
            )
            application.positions
          end

          def task_teams_for_work_card(work_card)
            members = Decidim::Volunteering::Offers::OfferTaskTeamMember.where(decidim_user_id: work_card.user.id)
            members.map(&:offer_task_team).select { |team| team.decidim_volunteering_offer_id == offer.id }
          end

          def check_if_leader(task_team, user)
            task_team.leader&.user&.id == user.id
          end

          def total_hours(work_card)
            work_card.work_card_entries.sum(:hours)
          end

          def download_pdf
            # Check if work card has entries and is in final state
            unless @work_card.final? && @work_card.work_card_entries.any?
              flash[:alert] = t("work_card_not_ready", scope: "decidim.volunteering.offers.admin.work_cards")
              redirect_to offer_work_card_path(offer_id: offer.id, id: @work_card.id)
              return
            end

            pdf_service = Decidim::Volunteering::WorkCards::WorkCardPdfService.new(
              @work_card,
              controller: self,
              organization: current_organization
            )

            unless pdf_service.send_pdf_download
              flash[:alert] = t("work_card_pdf_error", scope: "decidim.volunteering.offers.admin.work_cards")
              redirect_to offer_work_card_path(offer_id: offer.id, id: @work_card.id)
            end
          end

          def has_offer_events?(work_card)
            @offer_events = Decidim::Volunteering::Offers::OfferEventBlockRegistration
                            .joins(:offer_application)
                            .joins(offer_event_block: { offer_event: :offer })
                            .where(decidim_volunteering_offer_applications: { decidim_user_id: work_card.user.id })
                            .where(decidim_volunteering_offers: { id: work_card.offer.id })
                            .where(withdrawal_at: nil) # Only active registrations
                            .where("decidim_volunteering_offer_event_blocks.start_at <= :current_time AND decidim_volunteering_offer_event_blocks.end_at <= :current_time ", current_time: Time.zone.now)
                            .includes(offer_event_block: { offer_event: :offer })
            @offer_events.any?
          end

          def default_params
            {
              work_card_entries: form(WorkCardEntryForm).from_params({})
            }
          end

          def work_card
            @work_card ||= WorkCard.find(params[:id])
          end

          def work_card_params
            params.permit(
              work_card_entries_attributes: [:id, :event_name, :start_date, :start_time, :end_date, :end_time, :hours, :_method]
            )
          end

          def set_breadcrumbs
            return unless work_card.present?

            controller_breadcrumb_items << {
              label: work_card.user.full_name,
              active: true
            }
          end
        end
      end
    end
  end
end
