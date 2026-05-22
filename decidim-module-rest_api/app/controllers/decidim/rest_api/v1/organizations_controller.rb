# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      class OrganizationsController < ApplicationController
        include Rails.application.routes.url_helpers

        include Paginable
        include PaginationMetadata

        def index
          organizations = paginate(Organizations::OrganizationsQuery.for(current_organization, permitted_params))

          render json: {
            data: organizations.map { |organization| serializer.serialize(organization) },
            metadata: get_pagination_metadata(organizations)
          }
        end

        def show
          organization = Organizations::OrganizationQuery.for(params[:id], current_organization)
          render json: serializer.serialize(organization)
        end

        private

        def permitted_params
          params.permit(:page, :page_size, :sort_by, :sort_dir, :query)
        end

        def serializer
          @oserializer ||= Decidim::RestApi::V1::OrganizationSerializer.new(current_organization)
        end
      end
    end
  end
end
