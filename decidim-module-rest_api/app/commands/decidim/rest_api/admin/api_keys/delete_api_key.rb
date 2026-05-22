# frozen_string_literal: true

module Decidim
  module RestApi
    module Admin
      module ApiKeys
        class DeleteApiKey < Decidim::Command

          def initialize(api_key)
            @api_key = api_key
          end

          def call
            @api_key.destroy
            broadcast(:ok)
          end
        end
      end
    end
  end
end
