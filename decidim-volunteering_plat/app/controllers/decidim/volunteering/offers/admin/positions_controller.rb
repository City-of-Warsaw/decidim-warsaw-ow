# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class PositionsController < ApplicationController
          include Decidim::FilterResource
          include Decidim::FilterableResource
          include Decidim::Admin::Filterable
          include Decidim::Paginable
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::Volunteering::Offers::Admin::IndividualApplicationsSortable
          include Decidim::Volunteering::Offers::VolunteerLimits
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          layout "decidim/admin/offers/offer"

          helper_method :offer_applicants, :positions_limit_reached?

          before_action :set_breadcrumbs
          before_action :check_offer_modifiable, only: [:new, :create, :edit, :update, :destroy, :remove_assignment]

          def index
            enforce_permission_to(:manage, :positions, offer:)
            @positions = filtered_collection
            @offer = offer
            @new_position = @offer.positions.build
          end

          def show
            enforce_permission_to(:manage, :positions, offer:)
            @position = position
            @applications = position.applications.includes(user: :additional_data)
                                    .where(application_status: %w(accepted awaiting in_recruitment))
                                    .order("decidim_volunteering_user_additional_data.last_name ASC")
          end

          def new
            enforce_permission_to(:manage, :positions, offer:)
            
            if positions_limit_reached?
              flash[:alert] = I18n.t("max_positions_reached", scope: "decidim.admin.volunteering.offers.positions", max: MAX_POSITIONS_PER_OFFER)
              redirect_to offer_positions_path(offer)
              return
            end
            
            @position = offer.positions.build
            @form = form(Decidim::Volunteering::Offers::PositionForm).instance
          end

          def edit
            enforce_permission_to(:manage, :positions, offer:)
            @form = form(Decidim::Volunteering::Offers::PositionForm).from_model(position)
          end

          def create
            enforce_permission_to(:manage, :positions, offer:)
            @form = form(Decidim::Volunteering::Offers::PositionForm).from_params(params, offer_id: params[:offer_id])
            Decidim::Volunteering::Offers::Positions::Admin::CreateAndAssignOfferPosition.call(@form, offer) do
              on(:ok) do
                flash[:notice] = I18n.t("success", scope: "decidim.admin.volunteering.offers.positions.create")
                redirect_to offer_positions_path(offer)
              end
              on(:ok_with_skipped) do |position, skipped_count, assigned_count|
                flash[:warning] = I18n.t("success_with_skipped", scope: "decidim.admin.volunteering.offers.positions.create", 
                                        assigned: assigned_count, skipped: skipped_count)
                redirect_to offer_positions_path(offer)
              end
              on(:invalid) do
                flash[:alert] = I18n.t("error", scope: "decidim.admin.volunteering.offers.positions.create")
                render :new
              end
            end
          end

          def destroy
            enforce_permission_to(:manage, :positions, offer:)
            Decidim::Volunteering::Offers::Positions::Admin::DeletePosition.call(position, offer) do
              on(:ok) do
                flash[:notice] = I18n.t("success", scope: "decidim.admin.volunteering.offers.positions.destroy")
                redirect_to offer_positions_path(offer)
              end
            end
          end

          def update
            enforce_permission_to(:manage, :positions, offer:)
            @form = form(Decidim::Volunteering::Offers::PositionForm).from_params(params, position_id: params[:id], offer_id: params[:offer_id])
            Decidim::Volunteering::Offers::Positions::Admin::UpdatePosition.call(@form, position) do
              on(:ok) do
                flash[:notice] = I18n.t("success", scope: "decidim.admin.volunteering.offers.positions.update")
                redirect_to offer_positions_path(offer)
              end

              on(:invalid) do
                flash[:alert] = I18n.t("error", scope: "decidim.admin.volunteering.offers.positions.update")
                render :edit
              end
            end
          end

          def remove_assignment
            enforce_permission_to(:manage, :positions, offer:)
            application = OfferApplication.find(params[:application_id])
            Positions::Admin::RemovePositionAssignment.call(application, position, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("success", scope: "decidim.admin.volunteering.offers.positions.remove_assignment")
                redirect_to offer_position_path(offer, position)
              end
              on(:invalid) do
                flash[:alert] = I18n.t("error", scope: "decidim.admin.volunteering.offers.positions.remove_assignment")
                redirect_to offer_position_path(offer, position)
              end
            end
          end

          private

          def base_query
            collection
          end

          def collection
            @positions ||= Decidim::Volunteering::Offers::Admin::OfferPositions.new(offer).query
          end

          def position
            @position ||= collection.find(params[:id]) if params[:id].present?
          end

          def position_params
            params.require(:offer_position).permit(:name)
          end

          def offer_applicants
            @offer_applicants ||= offer.applicants
                                       .left_outer_joins(applications: [:positions])
                                       .includes(:additional_data, applications: [:positions])
                                       .references(:additional_data, applications: [:positions])
                                       .where(applications: { offer: })
                                       .where(applications: { application_status: %w(accepted awaiting in_recruitment) })
                                       .where.not(id: current_user.id)
                                       .order("additional_data.last_name": :asc)
          end

          def set_breadcrumbs
            return unless params[:id].present?

            controller_breadcrumb_items << {
              label: translated_attribute(position.title),
              url: offer_position_path(offer, position),
              active: true
            }
          end

          def positions_limit_reached?
            offer.positions.count >= MAX_POSITIONS_PER_OFFER
          end
        end
      end
    end
  end
end
