# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      class OrganizationsController < ApplicationController
        include Rails.application.routes.url_helpers

        include Paginable
        include PaginationMetadata
        include ValidableParams

        def index
          organizations = paginate(Organizations::OrganizationsQuery.for(current_organization, permitted_params))

          render json: {
            dane: organizations.map { |organization| serializer.serialize(organization) },
            metadane: get_pagination_metadata(organizations)
          }
        end

        def show
          organization = Organizations::OrganizationQuery.for(params[:id], current_organization)
          render json: serializer.serialize(organization)
        end

        private

        def permitted_params
          params.permit(:page, :page_size, :sort_by, :sort_dir, :query, :locale)
        end

        def params_schema
          Dry::Schema.Params do
            optional(:locale).maybe(:string, included_in?: I18n.available_locales.map(&:to_s))
            optional(:query).maybe(:string)
          end
        end

        def serializer
          @oserializer ||= Decidim::RestApi::V1::OrganizationSerializer.new(current_organization, response_locale)
        end
      end
    end
  end
end
