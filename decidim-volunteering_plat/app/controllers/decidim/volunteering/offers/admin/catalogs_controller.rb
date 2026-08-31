module Decidim
  module Volunteering
    module Offers
      module Admin
        class CatalogsController < ApplicationController
          include Decidim::Admin::Filterable
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::Volunteering::Offers::Admin::OfferFilesSortable
          include Decidim::VolunteeringPlat::Paginable
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          helper Decidim::Volunteering::Offers::Admin::RepositoryHelper
          helper Decidim::VolunteeringPlat::TagsHelper

          before_action :check_offer_modifiable, only: [:new, :create, :edit, :update, :destroy]

          def index
            enforce_permission_to(:manage, :offer_catalogs_and_files, offer:)
            @catalogs = paginate(filtered_collection)
            render layout: "decidim/admin/offers/offer"
          end

          def new
            enforce_permission_to(:manage, :offer_catalogs_and_files, offer:)
            @form = form(Decidim::Volunteering::Offers::Admin::CatalogForm).from_params({}, offer:)
          end

          def edit
            enforce_permission_to(:manage, :offer_catalogs_and_files, offer:)
            @catalog = Decidim::Volunteering::Offers::OfferCatalog.find(params[:id])
            @form = form(Decidim::Volunteering::Offers::Admin::CatalogForm).from_model(@catalog, offer:)
          end

          def show
            enforce_permission_to(:manage, :offer_catalogs_and_files, offer:)
            @catalog = Decidim::Volunteering::Offers::OfferCatalog.find(params[:id])
            @collection ||= OfferFilesQuery.new(offer, filter_params, params[:id]).query
            @files = paginate(filtered_collection)
            render layout: "decidim/admin/offers/offer"
          end

          def create
            enforce_permission_to(:manage, :offer_catalogs_and_files, offer:)
            @form = form(Decidim::Volunteering::Offers::Admin::CatalogForm).from_params(params, offer:)
            Decidim::Volunteering::Offers::Admin::CreateCatalog.call(@form, offer) do
              on(:ok) do
                flash[:notice] = I18n.t("catalogs.create.success", scope: "decidim.volunteering.admin")
                redirect_to offer_catalogs_path(offer_id: offer.id)
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("catalogs.create.error", scope: "decidim.volunteering.admin")
                render :new
              end
            end
          end

          def update
            enforce_permission_to(:manage, :offer_catalogs_and_files, offer:)
            @catalog = Decidim::Volunteering::Offers::OfferCatalog.find(params[:id])
            @form = form(Decidim::Volunteering::Offers::Admin::CatalogForm).from_params(params, offer:)
            Decidim::Volunteering::Offers::Admin::UpdateCatalog.call(@form, @catalog, offer) do
              on(:ok) do
                flash[:notice] = I18n.t("catalogs.update.success", scope: "decidim.volunteering.admin")
                redirect_to offer_catalogs_path(offer_id: offer.id)
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("catalogs.update.error", scope: "decidim.volunteering.admin")
                render :edit
              end
            end
          end

          def destroy
            enforce_permission_to(:manage, :offer_catalogs_and_files, offer:)
            @catalog = Decidim::Volunteering::Offers::OfferCatalog.find(params[:id])
            Decidim::Volunteering::Offers::Admin::DestroyCatalog.call(@catalog, offer) do
              on(:ok) do
                flash[:notice] = I18n.t("catalogs.destroy.success", scope: "decidim.volunteering.admin")
                redirect_to offer_catalogs_path(offer_id: offer.id)
              end
            end
          end

          private

          def base_query
            collection
          end

          def collection
            @collection ||= OfferCatalogsQuery.new(offer, filter_params).query
          end

          def filter_params
            params[:q]
          end
        end
      end
    end
  end
end
