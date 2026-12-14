# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OffersDeletedController < Decidim::Volunteering::Offers::Admin::ApplicationController

          helper Decidim::Volunteering::Offers::Admin::ApplicationHelper
          helper Decidim::Volunteering::Offers::Admin::OffersHelper

          include Decidim::ResourceHelper
          include Paginable
          include Decidim::Volunteering::Offers::Admin::Filterable
          include Decidim::Volunteering::Offers::Admin::StatusBasedActionsProvider
          include Decidim::Volunteering::Offers::Admin::OffersExportable

          layout "decidim/admin/offers/offers"

          before_action :check_manage_permissions

          helper_method :applied_filter?, :created_at_options, :status_options, :institution_options, :registration_method_options, :show_status_filter?, :default_status_value

          def index
            @volunteering_offers = filtered_collection

            respond_to do |format|
              format.html
              format.json { render json: @volunteering_offers }
            end
          end

          def base_query
            deleted_offers
          end

          def offers
            @offers ||= Decidim::Volunteering::Offers::Admin::CurrentUserDeletedOffers.for(current_organization, current_user)
          end

          # Override filtered_collection to support grouped statuses
          # Note: Deleted offers don't have revision drafts, so no need for revision title search
          def filtered_collection
            paginate(filtered_offers_scope)
          end

          # Filtered deleted offers without pagination, so the export returns every matching row.
          def filtered_offers_scope
            params_for_ransack = ransack_params.except(:status_eq)
            result = base_query.ransack(params_for_ransack, auth_object: :admin).result

            if ransack_params[:status_eq].present?
              status = ransack_params[:status_eq]
              statuses_to_search = case status
                                   when "verifying"
                                     %w(verifying published_verifying)
                                   when "changes_required"
                                     %w(changes_required published_changes_required)
                                   else
                                     [status]
                                   end

              result = result.where(status: statuses_to_search)
            end

            result.preload(:institution, :categories, drafts: :categories).order(created_at: :desc)
          end

          def destroy
            deleted_offer = offers.find(params[:id])
            
            Decidim::Volunteering::Offers::Admin::DestroyOffer.call(deleted_offer, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("destroy.success", scope: "volunteering_plat.notices.crud")
              end

              on(:invalid) do
                flash[:alert] = I18n.t("destroy.cannot", scope: "volunteering_plat.notices.crud")
              end

              redirect_to deleted_offers_path
            end
          end

          private

          def export_filename_prefix
            "oferty_kosz"
          end

          def export_list_name
            "deleted"
          end

          def check_manage_permissions
            enforce_permission_to(:manage_deleted, :volunteering_offers)
          end

          # Override status_options to show only deleted-related statuses
          def status_options
            [
              [I18n.t("decidim.volunteering.offers.offer_status.deleted"), 'deleted']
            ].sort_by { |status| ActiveSupport::Inflector.transliterate(status.first).downcase }
          end

          # Hide status filter since there's only one status option
          def show_status_filter?
            false
          end

          # Default status value for deleted offers
          def default_status_value
            'deleted'
          end
        end
      end
    end
  end
end
