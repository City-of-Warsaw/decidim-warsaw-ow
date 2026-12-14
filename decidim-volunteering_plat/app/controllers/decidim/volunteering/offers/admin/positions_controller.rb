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

          helper MobileActionsHelper
          helper PositionFormHelper
          helper Decidim::Volunteering::Offers::Admin::MessagesHelper

          layout "decidim/admin/offers/offer"

          helper_method :offer_applicants, :assigned_application_ids, :pending_assignment_ids, :persisted_assignment_ids,
                        :pending_assignments, :offer, :offer_applicants_collection, :position, :positions_limit_reached?, :assigned_position_applications

          before_action :set_breadcrumbs
          before_action :check_offer_modifiable, only: [:new, :create, :edit, :update, :destroy, :remove_assignment]

          VISIBLE_VOLUNTEERS_LIMIT = 20
          SHOW_APPLICATION_STATUSES = %w(accepted awaiting in_recruitment).freeze

          def index
            enforce_permission_to(:manage, :positions, offer:)
            @positions = filtered_collection
            @offer = offer
            @new_position = @offer.positions.build
          end

          def show
            enforce_permission_to(:manage, :positions, offer:)
            @position = position
            @applications = paginate(
              Decidim::Volunteering::Accounts::ProfileNameOrder.order_relation(
                position.applications.includes(user: :additional_data).where(application_status: SHOW_APPLICATION_STATUSES),
                last_name: ->(application) { application.user&.additional_data&.last_name },
                first_name: ->(application) { application.user&.additional_data&.first_name }
              ).includes(user: :additional_data)
            )
            @all_filtered_ids = @applications.pluck(:decidim_user_id)
            @total_count = @applications.total_count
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

          def send_message_to_selected
            enforce_permission_to(:manage, :messages, offer:)

            member_ids = params[:member_ids]

            if member_ids.blank?
              flash[:alert] = I18n.t("no_members_selected", scope: "decidim.admin.volunteering.offers.positions")
              return redirect_to offer_position_path(offer, position)
            end

            members = Decidim::Volunteering::Offers::OfferApplicationPosition.joins(application: :user)
                                                                             .where(position:, user: { id: member_ids })

            recipient_ids = members.pluck(:decidim_user_id).join(',')
            return_to = offer_position_path(offer, position)

            redirect_to new_offer_message_path(offer,
                                               recipient_ids:,
                                               selection_mode: "people",
                                               scope: "position",
                                               scope_id: position.id,
                                               tab: :sent,
                                               return_to:)
          end

          def send_message_to_all
            enforce_permission_to(:manage, :messages, offer:)

            redirect_to new_offer_message_path(offer,
                                               selection_mode: "criteria",
                                               position_ids: [position.id],
                                               scope: "position",
                                               scope_id: position.id,
                                               tab: :sent,
                                               return_to: offer_position_path(offer, position))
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
            @offer_applicants ||= Decidim::Volunteering::Accounts::ProfileNameOrder.order_relation(
              offer.applicants
                   .left_outer_joins(applications: [:positions])
                   .includes(:additional_data, applications: [:positions])
                   .references(:additional_data, applications: [:positions])
                   .where(applications: { offer: })
                   .where(applications: { application_status: SHOW_APPLICATION_STATUSES })
                   .where.not(id: current_user.id),
              last_name: ->(user) { user.additional_data&.last_name },
              first_name: ->(user) { user.additional_data&.first_name }
            ).includes(:additional_data, applications: [:positions])
          end

          def set_breadcrumbs
            return unless params[:id].present?

            controller_breadcrumb_items << {
              label: translated_attribute(position.title),
              url: offer_position_path(offer, position),
              active: true
            }
          end

          def offer_applicants_collection
            @offer_applicants_collection ||= paginate(assigned_position_applications).per(VISIBLE_VOLUNTEERS_LIMIT)
          end

          def assigned_application_ids
            pending_assignment_ids + persisted_assignment_ids
          end

          def assigned_position_applications
            return OfferApplication.none unless @form&.position_members.present?

            Decidim::Volunteering::Offers::OfferApplicationNameOrder.order_relation(
              OfferApplication.includes(user: :additional_data, offer_tags: [], task_teams: []).where(id: @form.position_members),
              attribute: :last_name,
              secondary: :first_name
            )
          end

          def offer
            @offer ||= Offer.find(params[:offer_id])
          end

          def pending_assignments
            return OfferApplication.none if pending_assignment_ids.empty?

            OfferApplication
              .includes(user: [:additional_data, { applications: [:positions, :offer_tags] }])
              .where(id: pending_assignment_ids)
          end

          def pending_assignment_ids
            @pending_assignment_ids ||= (params.dig(:position, :position_members) || {}).keys.map(&:to_i) - persisted_assignment_ids
          end

          def persisted_assignment_ids
            return [] if position.blank?

            @persisted_assignment_ids ||= position.applications.select(:id).pluck(:id)
          end

          def positions_limit_reached?
            offer.positions.count >= MAX_POSITIONS_PER_OFFER
          end
        end
      end
    end
  end
end
