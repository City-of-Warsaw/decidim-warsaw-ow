# frozen_string_literal: true

module Decidim
  module Volunteering
    module Utils
      module Admin
        class GeocodingController < ApplicationController

          def geocode
            respond_to do |format|
              format.json do
                render json: Decidim::Volunteering::GeocodingService.geocode(params)
              end
            end
          end
        end
      end
    end
  end
end
