# frozen_string_literal: true

module Decidim
  module RestApi
    module RoutesHelper
      include Rails.application.routes.url_helpers

      def event_url(event, organization)
        Volunteering::Events::Engine.routes.url_helpers.event_url(event, **url_options(organization))
      end

      def offer_url(offer, organization)
        Volunteering::Offers::Engine.routes.url_helpers.offer_url(offer, **url_options(organization))
      end

      def organizer_url(institution, organization)
        Volunteering::Institutions::Engine.routes.url_helpers.institution_url(institution, **url_options(organization))
      end

      private

      # Takes the protocol and port from the mailer configuration, so links match the public portal URL
      def url_options(organization)
        Rails.application.config.action_mailer.default_url_options.to_h.slice(:protocol, :port).merge(host: organization.host)
      end
    end
  end
end
