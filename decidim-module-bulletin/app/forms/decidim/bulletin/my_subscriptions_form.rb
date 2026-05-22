# frozen_string_literal: true

module Decidim
  module Bulletin
    class MySubscriptionsForm < Decidim::Form
      attribute :newsletter_consent, :boolean

      def map_model(user)
        key = newsletter_consent_key(user.additional_data)
        self.newsletter_consent = user.additional_data&.given_consents&.[](key).present?
      end

      private

      # Returns the given_consents key that drives newsletter subscription.
      # Adults use "rodo"; minors have a separate guardian-granted newsletter
      # consent stored under "rodo_2_non_adult".
      def newsletter_consent_key(additional_data)
        return "rodo" if additional_data.nil? || additional_data.is_adult || additional_data.volunteering_institution_id.present?

        "rodo_2_non_adult"
      end
    end
  end
end
