# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class TagsController < ApplicationController
          include Decidim::FilterResource
          include Decidim::FilterableResource
          include Decidim::Admin::Filterable
          include Decidim::Paginable
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::Volunteering::Offers::Admin::IndividualApplicationsSortable
          include Decidim::Volunteering::Offers::VolunteerLimits
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck
          include PaginateHelper

          helper MobileActionsHelper
          helper TagFormHelper
          helper Decidim::Volunteering::Offers::Admin::MessagesHelper

          layout "decidim/admin/offers/offer"

          helper_method :offer_applicants, :assigned_application_ids, :pending_assignments, :pending_assignment_ids, :persisted_assignment_ids, :offer_applicants_collection, :tags_limit_reached?

          before_action :set_breadcrumbs
          before_action :check_offer_modifiable, only: [:new, :create, :edit, :update, :destroy, :remove_assignment]

          VISIBLE_VOLUNTEERS_LIMIT = 20

          def index
            enforce_permission_to(:manage, :tags, offer:)
            @tags = filtered_collection
            @offer = offer
            @new_tag = @offer.offer_tags.build
          end

          def show
            enforce_permission_to(:manage, :tags, offer:)
            @tag = tag
            @applications = paginate(
              Decidim::Volunteering::Accounts::ProfileNameOrder.order_relation(
                tag.offer_applications.includes(user: :additional_data),
                last_name: ->(application) { application.user&.additional_data&.last_name },
                first_name: ->(application) { application.user&.additional_data&.first_name }
              ).includes(user: :additional_data)
            )
            @all_filtered_ids = @applications.pluck(:decidim_user_id)
            @total_count = @applications.total_count
          end

          def new
            enforce_permission_to(:manage, :tags, offer:)

            if tags_limit_reached?
              flash[:alert] = I18n.t("max_tags_reached", scope: "decidim.admin.volunteering.offers.tags", max: MAX_TAGS_PER_OFFER)
              redirect_to offer_tags_path(offer)
              return
            end

            @tag = offer.offer_tags.build
            @form = form(Decidim::Volunteering::Offers::Admin::OfferTagForm).instance
            @form.offer_tag_ids = params[:tag_ids] if params[:tag_ids].present?
          end

          def edit
            enforce_permission_to(:manage, :tags, offer:)
            @form = form(Decidim::Volunteering::Offers::Admin::OfferTagForm).from_model(tag)
          end

          def create
            enforce_permission_to(:manage, :tags, offer:)
            @form = form(Decidim::Volunteering::Offers::Admin::OfferTagForm).from_params(params, offer_id: params[:offer_id])
            Decidim::Volunteering::Offers::Tags::Admin::CreateAndAssignOfferTag.call(@form, offer) do
              on(:ok) do
                flash[:notice] = I18n.t("success", scope: "decidim.admin.volunteering.offers.tags.create")
                redirect_to offer_tags_path(offer)
              end
              on(:ok_with_skipped) do |tag, skipped_count, assigned_count|
                flash[:warning] = I18n.t("success_with_skipped", scope: "decidim.admin.volunteering.offers.tags.create",
                                        assigned: assigned_count, skipped: skipped_count)
                redirect_to offer_tags_path(offer)
              end
              on(:invalid) do
                flash[:alert] = I18n.t("error", scope: "decidim.admin.volunteering.offers.tags.create")
                render :new
              end
            end
          end

          def destroy
            enforce_permission_to(:manage, :tags, offer:)
            @tag = tag
            Decidim::Volunteering::Offers::Tags::Admin::DeleteOfferTag.call(offer, current_user, @tag) do
              on(:ok) do
                flash[:notice] = I18n.t("success", scope: "decidim.admin.volunteering.offers.tags.destroy")
                redirect_to offer_tags_path(offer)
              end
              on(:invalid) do
                flash[:alert] = I18n.t("error", scope: "decidim.admin.volunteering.offers.tags.destroy")
                redirect_to offer_tags_path(offer)
              end
            end
          end

          def update
            enforce_permission_to(:manage, :tags, offer:)
            @form = form(Decidim::Volunteering::Offers::Admin::OfferTagForm).from_params(params, tag_id: params[:id], offer_id: params[:offer_id])
            Decidim::Volunteering::Offers::Tags::Admin::UpdateTag.call(@form, tag) do
              on(:ok) do
                flash[:notice] = I18n.t("success", scope: "decidim.admin.volunteering.offers.tags.update")
                redirect_to offer_tags_path(offer)
              end

              on(:invalid) do
                flash[:alert] = I18n.t("error", scope: "decidim.admin.volunteering.offers.tags.update")
                render :edit
              end
            end
          end

          def remove_assignment
            enforce_permission_to(:manage, :tags, offer:)
            application = OfferApplication.find(params[:application_id])
            Tags::Admin::RemoveTagFromOfferApplication.call(offer, current_user, tag, application.id) do
              on(:ok) do
                flash[:notice] = I18n.t("success", scope: "decidim.admin.volunteering.offers.tags.remove_assignment")
                redirect_to offer_tag_path(offer, tag)
              end
              on(:invalid) do
                flash[:alert] = I18n.t("error", scope: "decidim.admin.volunteering.offers.tags.remove_assignment")
                redirect_to offer_tag_path(offer, tag)
              end
            end
          end

          def send_message_to_selected
            enforce_permission_to(:manage, :messages, offer:)

            member_ids = params[:member_ids]

            if member_ids.blank?
              flash[:alert] = I18n.t("no_members_selected", scope: "decidim.admin.volunteering.offers.tags")
              return redirect_to offer_tag_path(offer, tag)
            end

            members = OfferApplicationTag.joins(offer_application: :user)
                                         .where(offer_tag: tag, user: { id: member_ids })

            redirect_to new_offer_message_path(offer,
                                               recipient_ids: members.pluck(:decidim_user_id).join(","),
                                               selection_mode: "people",
                                               scope: "tag",
                                               scope_id: tag.id,
                                               tab: :sent,
                                               return_to: offer_tag_path(offer, tag))
          end

          def send_message_to_all
            enforce_permission_to(:manage, :messages, offer:)

            redirect_to new_offer_message_path(offer,
                                               selection_mode: "criteria",
                                               tag_ids: [tag.id],
                                               scope: "tag",
                                               scope_id: tag.id,
                                               tab: :sent,
                                               return_to: offer_tag_path(offer, tag))
          end

          private

          def base_query
            collection
          end

          def collection
            @tags ||= Decidim::Volunteering::Offers::Admin::OfferTags.new(offer).query
          end

          def tag
            @tag ||= collection.find(params[:id]) if params[:id].present?
          end

          def tag_params
            params.require(:offer_tag).permit(:name)
          end

          def offer_applicants_collection
            @offer_applicants_collection ||= paginate(offer_applicants).per(VISIBLE_VOLUNTEERS_LIMIT)
          end

          def offer_applicants
            return pending_assignments if tag.blank?

            @offer_applicants ||= Decidim::Volunteering::Offers::OfferApplicationNameOrder.order_relation(
              OfferApplication.joins(:offer_application_tags).includes(:offer_application_tags).where(id: persisted_assignment_ids),
              attribute: :last_name,
              secondary: :first_name
            ).includes(:offer_application_tags)
          end

          def pending_assignments
            return OfferApplication.none if pending_assignment_ids.empty?

            OfferApplication
              .includes(user: [:additional_data, { applications: [:positions, :offer_tags] }])
              .where(id: pending_assignment_ids)
          end

          def assigned_application_ids
            pending_assignment_ids + persisted_assignment_ids
          end

          def pending_assignment_ids
            @pending_assignment_ids ||= (params.dig(:offer_tag, :tag_members) || {}).keys.map(&:to_i) - persisted_assignment_ids
          end

          def persisted_assignment_ids
            return [] if tag.blank?

            @persisted_assignment_ids ||= tag.offer_applications.select(:id).pluck(:id)
          end

          def set_breadcrumbs
            return unless params[:id].present?

            controller_breadcrumb_items << {
              label: tag.name,
              url: offer_tag_path(offer, tag),
              active: true
            }
          end

          def tags_limit_reached?
            offer.offer_tags.count >= MAX_TAGS_PER_OFFER
          end
        end
      end
    end
  end
end
