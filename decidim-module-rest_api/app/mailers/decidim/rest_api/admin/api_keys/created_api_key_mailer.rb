# frozen_string_literal: true

module Decidim
  module RestApi
    module Admin
      module ApiKeys
        class CreatedApiKeyMailer < Decidim::ApplicationMailer
          helper Decidim::ApplicationHelper

          def api_key_email(email, api_key, organization)
            @api_key = api_key
            @organization = organization
            subject = I18n.t("subject", scope: "decidim.rest_api.admin.api_keys.mailer.create_api_key_mailer")
            mail(to: email, subject:)
          end
        end
      end
    end
  end
end
