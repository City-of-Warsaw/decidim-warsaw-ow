# frozen_string_literal: true

module Decidim
  module RestApi
    module Admin
      module ApiKeys
        class UpdateApiKey < Command

          attr_reader :api_key, :form

          def initialize(form, api_key)
            @form = form
            @api_key = api_key
          end

          def call
            return broadcast(:invalid, @form.errors) unless @form.valid?

            transaction do
              api_key.update!(attributes)
            end

            broadcast(:ok)
          end

          private

          def attributes
            {
              issued_to: form.issued_to,
              active: form.active
            }
          end
        end
      end
    end
  end
end
