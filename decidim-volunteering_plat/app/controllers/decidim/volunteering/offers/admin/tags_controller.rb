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

          layout "decidim/admin/offers/offer"

          helper_method :offer_applicants, :tags_limit_reached?

          before_action :set_breadcrumbs
          before_action :check_offer_modifiable, only: [:new, :create, :edit, :update, :destroy, :remove_assignment]

          def index
            enforce_permission_to(:manage, :tags, offer:)
            @tags = filtered_collection
            @offer = offer
            @new_tag = @offer.offer_tags.build
          end

          def show
            enforce_permission_to(:manage, :tags, offer:)
            @tag = tag
            @applications = tag.offer_applications.includes(user: :additional_data).order("decidim_volunteering_user_additional_data.last_name ASC")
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

          def offer_applicants
            @offer_applicants ||= offer.applicants
                                       .left_outer_joins(applications: :offer_tags)
                                       .includes(:additional_data, applications: :offer_tags)
                                       .references(:additional_data)
                                       .where(applications: { offer: })
                                       .where(applications: { application_status: ["accepted", "awaiting", "in_recruitment"] })
                                       .where.not(id: current_user.id)
                                       .order("decidim_volunteering_user_additional_data.last_name": :asc)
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
