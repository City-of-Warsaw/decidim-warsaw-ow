module Decidim
  module Volunteering
    module Offers
      module Admin
        class FilesController < ApplicationController
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::AttachmentsHelper
          include Decidim::Admin::Filterable
          include Decidim::VolunteeringPlat::Paginable
          include Decidim::TranslationsHelper
          include Decidim::Volunteering::Offers::Admin::OfferFilesSortable
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          helper Decidim::Volunteering::Offers::Admin::RepositoryHelper
          helper Decidim::VolunteeringPlat::TagsHelper

          helper_method :max_file_size

          before_action :set_breadcrumbs, except: [:index]
          before_action :check_offer_modifiable, only: [:new, :create, :edit, :update, :destroy]

          def index
            enforce_permission_to(:manage, :offer_catalogs_and_files, offer:)
            @files = paginate(filtered_collection)
            render layout: "decidim/admin/offers/offer"
          end

          def new
            enforce_permission_to(:manage, :offer_catalogs_and_files, offer:)
            @form = file_form.from_params(default_params, offer:)
          end

          def edit
            enforce_permission_to(:manage, :offer_catalogs_and_files, offer:)
            @file = Decidim::Volunteering::Offers::OfferFile.find(params[:id])
            @form = file_form.from_model(@file, offer:)
          end

          def create
            enforce_permission_to(:manage, :offer_catalogs_and_files, offer:)
            @form = file_form.from_params(params, offer:)
            Decidim::Volunteering::Offers::Admin::CreateFile.call(@form, offer, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("files.create.success", scope: "decidim.volunteering.admin")
                redirect_to decidim_admin_volunteering_offers.offer_files_path(offer_id: offer.id)
              end

              on(:invalid) do
                flash[:alert] = I18n.t("files.create.error", scope: "decidim.volunteering.admin")
                render :new
              end
            end
          end

          def update
            enforce_permission_to(:manage, :offer_catalogs_and_files, offer:)
            @file = Decidim::Volunteering::Offers::OfferFile.find(params[:id])
            @form = file_form.from_params(params, offer:)
            Decidim::Volunteering::Offers::Admin::UpdateFile.call(@form, @file) do
              on(:ok) do
                flash[:notice] = I18n.t("files.update.success", scope: "decidim.volunteering.admin")
                redirect_to decidim_admin_volunteering_offers.offer_files_path(offer_id: params[:offer_id])
              end

              on(:invalid) do
                flash[:alert] = I18n.t("files.update.error", scope: "decidim.volunteering.admin")
                render :edit
              end
            end
          end

          def destroy
            enforce_permission_to(:manage, :offer_catalogs_and_files, offer:)
            @file = Decidim::Volunteering::Offers::OfferFile.find(params[:id])
            Decidim::Volunteering::Offers::Admin::DestroyFile.call(@file, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("files.destroy.success", scope: "decidim.volunteering.admin")
                redirect_to decidim_admin_volunteering_offers.offer_files_path(offer_id: offer.id)
              end

              on(:invalid) do
                flash[:alert] = I18n.t("files.destroy.error", scope: "decidim.volunteering.admin")
                redirect_to decidim_admin_volunteering_offers.offer_files_path(offer_id: offer.id)
              end
            end
          end

          private

          def base_query
            order(collection)
          end

          def collection
            @collection ||= OfferFilesQuery.new(offer, filter_params).query
          end

          def filter_params
            params[:q]
          end

          def max_file_size
            @max_file_size_in_b = Decidim::OrganizationSettings.for(offer.organization).upload_maximum_file_size
            (@max_file_size_in_b.to_f / 1.megabyte).round(2)
          end

          def file_form
            form(Decidim::Volunteering::Offers::Admin::FileForm)
          end

          def default_params
            {
              name: nil,
              attachment: nil,
              catalog_id: nil,
              share: nil
            }
          end

          def set_breadcrumbs
            controller_breadcrumb_items << {
              label: I18n.t("offer_catalogs_and_files", scope: "decidim.admin.menu.offer_submenu"),
              url: decidim_admin_volunteering_offers.offer_catalogs_path(offer),
              active: true
            }
          end
        end
      end
    end
  end
end
