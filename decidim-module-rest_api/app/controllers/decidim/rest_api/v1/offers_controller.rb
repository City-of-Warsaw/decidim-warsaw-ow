# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      class OffersController < ApplicationController

        include Paginable
        include PaginationMetadata
        include ValidableParams

        def index
          offers = paginate(V1::Offers::OffersQuery.for(current_organization, permitted_params))

          render json: {
            dane: offers.map { |offer| serializer.serialize(offer) },
            metadane: get_pagination_metadata(offers)
          }
        end

        def show
          render json: serializer.serialize(V1::Offers::OfferQuery.for(params[:id]))
        end

        private

        def serializer
          @serializer ||= OfferSerializer.new(current_organization, response_locale)
        end

        def permitted_params
          params.permit(:page, :page_size, :sort_by, :sort_dir, :locale, :category, { :category => [] }, :organizer_id, :starts_after, :starts_before, :query)
        end

        def params_schema
          Dry::Schema.Params do
            optional(:locale).maybe(:string, included_in?: I18n.available_locales.map(&:to_s))
            optional(:starts_after).maybe(:string, format?: RestApi::Constants::DATE_FORMAT_PATTERN)
            optional(:starts_before).maybe(:string, format?: RestApi::Constants::DATE_FORMAT_PATTERN)
            optional(:query).maybe(:string)
          end
        end
      end
    end
  end
end
