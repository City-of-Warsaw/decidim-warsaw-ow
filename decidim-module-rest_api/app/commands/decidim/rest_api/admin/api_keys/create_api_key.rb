# frozen_string_literal: true

module Decidim
  module RestApi
    module Admin
      module ApiKeys
        class CreateApiKey < Command

          attr_reader :form

          def initialize(form)
            @form = form
          end

          def call
            return broadcast(:invalid, @form.errors) unless @form.valid?

            transaction do
              ApiKey.create!(attributes)
            end

            send_email_with_token
            broadcast(:ok)
          end

          private

          def attributes
            {
              issued_to: form.issued_to,
              active: form.active,
              token_digest: Digest::SHA256.hexdigest(form.token)
            }
          end

          def send_email_with_token
            ApiKeys::CreatedApiKeyMailer.api_key_email(form.email, form.token, form.current_organization).deliver_later
          end
        end
      end
    end
  end
end
