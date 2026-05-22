# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      class InstitutionsController < ApplicationController

        include Decidim::FilterResource
        include Decidim::VolunteeringPlat::Paginable
        include Decidim::Volunteering::Institutions::InstitutionsFilteringHelper

        helper Decidim::VolunteeringPlat::DataFormattingHelper
        helper Decidim::Volunteering::Institutions::InstitutionsHelper
        helper Decidim::Volunteering::Institutions::InstitutionsFilteringHelper

        helper_method :institution, :institutions

        def index
          @counters ||= counters
        end

        def show
          enforce_permission_to(:enter, :institution, institution:)
        end

        def search
          institutions = Decidim::Volunteering::Institutions::Institution.active.published.where(regon: params[:regon], decidim_organization_id: current_organization.id).collect { |institution|
            {
              id: institution.id,
              name: institution.name
            }
          }

          respond_to do |format|
            format.json { render json: institutions }
          end
        end

        private

        def institution
          @institution ||= begin
            found_institution = Decidim::Volunteering::Institutions::Institution.find(params[:id])
            # Always show the main institution on public pages, never drafts
            found_institution.main_institution
          end
        end

        def insitutions_query
          Decidim::Volunteering::Institutions::FilteredInstitutions.for(current_organization, filter_params)
        end

        def institutions
          @institutions ||= paginate(insitutions_query)
        end

        def counters
          @counters ||= Decidim::Volunteering::Institutions::InstitutionsFilteringCounters.for(current_organization)
          @district_counters = get_district_counters(@counters[:district])
        end

        def default_filter_params
          {
            without_offers: false,
            district: []
          }
        end
      end
    end
  end
end
