# frozen_string_literal: true

module Decidim
  module RestApi
    # Register of offers already counted as published. An offer is counted once,
    # no matter how many times it is re-verified, expired or published again.
    class StatisticsPublishedOffer < ApplicationRecord
      belongs_to :organization, class_name: "Decidim::Organization", foreign_key: "decidim_organization_id"

      validates :offer_id, presence: true, uniqueness: { scope: :decidim_organization_id }
    end
  end
end
