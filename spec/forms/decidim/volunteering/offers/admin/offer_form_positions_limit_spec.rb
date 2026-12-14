# frozen_string_literal: true

require "rails_helper"

# WUM-2827: more than 20 positions raised NoMethodError (HTTP 500) instead of the limit message,
# because of a typo in the error arguments. Found by e2e case TC-OFR-230.
RSpec.describe Decidim::Volunteering::Offers::Admin::OfferForm do
  describe "positions limit" do
    subject(:form) { described_class.new(positions_enabled: true, positions: Array.new(limit + 1) { |i| { title: { "pl" => "S#{i}" } } }) }

    let(:limit) { Decidim::Volunteering::Offers::VolunteerLimits::MAX_POSITIONS_PER_OFFER }

    it "adds the limit message to positions" do
      form.send(:min_max_positions)
      expect(form.errors[:positions]).to include(I18n.t("decidim.volunteering.offers.admin.errors.positions.max", max: limit))
    end
  end
end
