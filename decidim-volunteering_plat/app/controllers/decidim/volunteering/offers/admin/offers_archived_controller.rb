# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class OffersArchivedController < Decidim::Volunteering::Offers::Admin::ApplicationController

          include Decidim::ResourceHelper
          include Paginable
          include Decidim::Volunteering::Offers::Admin::Filterable
          include Decidim::Volunteering::Offers::Admin::StatusBasedActionsProvider
          include Decidim::Volunteering::Offers::Admin::OffersExportable

          layout "decidim/admin/offers/offers"

          helper Decidim::Volunteering::Offers::Admin::OffersHelper

          before_action :check_manage_permissions

          helper_method :applied_filter?, :created_at_options, :status_options, :institution_options, :registration_method_options,
                        :institution_can_create_offers?, :institution_status_message, :show_status_filter?, :default_status_value

          def index
            @volunteering_offers = filtered_collection

            respond_to do |format|
              format.html # show.html.erb
              format.json { render json: @volunteering_offers }
            end
          end

          def base_query
            archived_offers
          end

          def offers
            @offers ||= Decidim::Volunteering::Offers::Admin::CurrentUserArchivedOffers.for(current_organization, current_user)
          end

          def check_manage_permissions
            enforce_permission_to(:manage_archived, :volunteering_offers)
          end

          # Override filtered_collection to support grouped statuses
          # Note: Archived offers don't have revision drafts, so no need for revision title search
          def filtered_collection
            paginate(filtered_offers_scope)
          end

          # Filtered archived offers without pagination, so the export returns every matching row.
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

          private

          def export_filename_prefix
            "oferty_archiwum"
          end

          def export_list_name
            "archived"
          end

          def institution_can_create_offers?
            institution = current_user&.organizer? ? current_user.institution : nil
            return false unless institution
            
            # Block only NEW status - organizer must wait for admin action
            institution.status != Institutions::Enums::InstitutionStatus::NEW
          end

          def institution_status_message
            return nil if institution_can_create_offers?
            
            institution = current_user&.organizer? ? current_user.institution : nil
            return nil unless institution

            case institution.status
            when 'new'
              I18n.t("institution_status.new", scope: "decidim.volunteering.admin.offers_list")
            when 'rejected'
              I18n.t("institution_status.rejected", scope: "decidim.volunteering.admin.offers_list")
            when 'deleted'
              I18n.t("institution_status.deleted", scope: "decidim.volunteering.admin.offers_list")
            else
              nil
            end
          end

          # Override status_options to show only archived-related statuses
          def status_options
            [
              [I18n.t("decidim.volunteering.offers.offer_status.archived"), 'archived']
            ].sort_by { |status| ActiveSupport::Inflector.transliterate(status.first).downcase }
          end

          # Hide status filter since there's only one status option
          def show_status_filter?
            false
          end

          # Default status value for archived offers
          def default_status_value
            'archived'
          end
        end
      end
    end
  end
end
