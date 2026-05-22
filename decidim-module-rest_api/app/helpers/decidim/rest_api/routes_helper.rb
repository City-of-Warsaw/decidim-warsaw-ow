# frozen_string_literal: true

module Decidim
  module RestApi
    module RoutesHelper
      include Rails.application.routes.url_helpers

      def event_url(event, organization)
        Volunteering::Events::Engine.routes.url_helpers.event_url(event, host: organization.host, port:)
      end

      def offer_url(offer, organization)
        Volunteering::Offers::Engine.routes.url_helpers.offer_url(offer, host: organization.host, port:)
      end

      def organizer_url(institution, organization)
        Volunteering::Institutions::Engine.routes.url_helpers.institution_url(institution, host: organization.host, port:)
      end

      private

      def port
        @port ||= Rails.application.config.action_mailer.default_url_options[:port]
      end
    end
  end
end
