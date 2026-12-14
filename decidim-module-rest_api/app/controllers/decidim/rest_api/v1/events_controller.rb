# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      class EventsController < ApplicationController

        include Paginable
        include PaginationMetadata
        include ValidableParams

        def index
          events = paginate(Events::EventsQuery.for(current_organization, permitted_params))

          render json: {
            dane: events.map { |events| serializer.serialize(events) },
            metadane: get_pagination_metadata(events)
          }
        end

        def show
          render json: serializer.serialize(Events::EventQuery.for(params[:id]))
        end

        private

        def serializer
          @serializer ||= EventSerializer.new(current_organization, response_locale)
        end

        def permitted_params
          params.permit(:page, :page_size, :sort_by, :sort_dir, :recipients, :main_category, :starts_after, :starts_before, :query, :locale)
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
