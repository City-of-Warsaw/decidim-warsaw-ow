# frozen_string_literal: true

module Decidim
  module RestApi
    # This controller is the abstract class from which all other controllers of
    # this engine inherit.
    #
    # Note that it inherits from `Decidim::ApplicationController`, which
    # override its layout and provide all kinds of useful methods.
    class ApplicationController < Decidim::ApplicationController

      before_action :authenticate_api

      rescue_from ActionController::RoutingError, with: :render_not_found
      rescue_from ActiveRecord::RecordNotFound, with: :render_not_found

      def authenticate_api
        authenticate_api_key || render_unauthorized
      end

      def authenticate_api_key
        token = auth_token

        return unless token

        token_record = ApiKey.active.find_by(token_digest: Digest::SHA256.hexdigest(token))

        return unless token_record

        token_record.update_last_used_at!
      end

      def render_not_found
        render json: { status: 404, komunikat: "Not Found" }, status: :not_found
      end

      def render_unauthorized
        render json: { status: 401, komunikat: "Unauthorized" }, status: :unauthorized
      end

      def auth_token
        authorization_header = request.headers.fetch("Authorization", nil)
        return unless authorization_header&.start_with?("Bearer")

        authorization_header.split.last
      end

      private

      # Language of the translated fields, validated by the params schema of the endpoint
      def response_locale
        params[:locale].presence || Decidim::PRIMARY_LOCALE
      end
    end
  end
end
