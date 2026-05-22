# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      module Admin
        class VolunteersDataController < ApplicationController
          include Decidim::Paginable
          include Decidim::TranslatableAttributes
          
          helper Decidim::VolunteeringPlat::DataFormattingHelper
          helper_method :volunteers

          def index
            enforce_permission_to(:read, :admin_dashboard)
            @volunteers = paginate(filtered_collection)
          end

          def show
            enforce_permission_to(:read, :admin_dashboard)
            @volunteer = current_organization.users.includes(:additional_data).find(params[:id])
            @applications = volunteer_applications(@volunteer)
          end

          def export_all_volunteers
            enforce_permission_to(:read, :admin_dashboard)
            export_all_volunteers_data
          end

          def export_volunteer_data
            enforce_permission_to(:read, :admin_dashboard)
            export_single_volunteer_data
          end

          private

          def filtered_collection
            @filtered_collection ||= begin
              # Get all users with volunteer role
              collection = current_organization.users
                            .with_role('vplat_volunteer')
                            .joins(:additional_data)
                            .includes(:additional_data)

              if params[:q].present?
                query = "%#{params[:q]}%"
                # Check if the query is a numeric ID
                if params[:q].match?(/^\d+$/)
                  user_id = params[:q].to_i
                  collection = collection.where(
                    "decidim_users.id = ? OR decidim_users.name ILIKE ? OR decidim_users.email ILIKE ? OR decidim_volunteering_user_additional_data.first_name ILIKE ? OR decidim_volunteering_user_additional_data.last_name ILIKE ?",
                    user_id, query, query, query, query
                  )
                else
                  collection = collection.where(
                    "decidim_users.name ILIKE ? OR decidim_users.email ILIKE ? OR decidim_volunteering_user_additional_data.first_name ILIKE ? OR decidim_volunteering_user_additional_data.last_name ILIKE ?",
                    query, query, query, query
                  )
                end
              end

              collection.order("decidim_volunteering_user_additional_data.first_name", "decidim_volunteering_user_additional_data.last_name")
            end
          end

          def volunteers
            @volunteers
          end

          def volunteer_applications(volunteer)
            Decidim::Volunteering::Offers::OfferApplication
              .joins(:offer)
              .joins("INNER JOIN decidim_volunteering_institutions ON decidim_volunteering_institutions.id = decidim_volunteering_offers.decidim_volunteering_institution_id")
              .where(user: volunteer)
              .includes(:offer, offer: :institution)
              .order(created_at: :desc)
          end

          def export_single_volunteer_data
            volunteer = current_organization.users.includes(:additional_data).find(params[:id])
            applications = volunteer_applications(volunteer)
            
            service = Decidim::Volunteering::Admin::VolunteerDataExportService.new(
              volunteer: volunteer,
              applications: applications,
              format: params[:format]
            )
            
            result = service.call
            
            send_data result[:content],
                      filename: result[:filename],
                      type: result[:content_type],
                      disposition: "attachment"
          end

          def export_all_volunteers_data
            service = Decidim::Volunteering::Admin::AllVolunteersExportService.new(
              volunteers: filtered_collection,
              format: params[:format]
            )
            
            result = service.call
            
            send_data result[:content],
                      filename: result[:filename],
                      type: result[:content_type],
                      disposition: "attachment"
          end
        end
      end
    end
  end
end
