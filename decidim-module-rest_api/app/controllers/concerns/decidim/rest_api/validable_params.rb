# frozen_string_literal: true

module Decidim
  module RestApi
    module ValidableParams
      extend ActiveSupport::Concern

      included do

        before_action :validate_params, only: [:index, :show]

        def validate_params
          return unless params_schema && permitted_params

          result = params_schema.call(permitted_params.to_h)
          if result.errors.to_h.present?
            return render json: { bledy: result.errors.to_h }, status: :unprocessable_entity
          end
        end
      end
    end
  end
end
