# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"

# WUM-2877: a district-only alert never matched. The query inner-joined categories, and an exact
# address keeps the district in address_district while districts stays empty.
RSpec.describe Decidim::Volunteering::Offers::OfferSubscribers do
  before do
    # rubocop:disable RSpec/AnyInstance -- no geocoding in tests
    allow_any_instance_of(Decidim::Volunteering::Offer).to receive(:geocode)
    # rubocop:enable RSpec/AnyInstance
  end

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:sport) { Decidim::Volunteering::Offers::Category.create!(organization:, title: { pl: "Sport", en: "Sport" }, category_name: "sport") }

  def subscription_for(districts: [], categories: [], offer_type: "individuals", confirmed: true)
    subscriber = Decidim::Volunteering::Offers::OfferSubscriber.create!(email: "alert-#{SecureRandom.hex(4)}@example.org")
    subscription = Decidim::Volunteering::Offers::OfferSubscription.create!(
      offer_type:,
      districts:,
      organization:,
      subscriber:,
      confirmed_at: (Time.current if confirmed)
    )
    categories.each do |category|
      Decidim::Volunteering::Offers::OfferSubscriptionCategory.create!(subscription:, category:)
    end
    subscription
  end

  def matching(offer, **overrides)
    described_class.new(offer, **overrides).query.to_a
  end

  it "matches a district-only subscription to an exact-address offer in that district" do
    offer = create(:offer, organization:, location_type: "exact_address", address_district: "bemowo", districts: [], recipients: ["individuals"])
    subscription = subscription_for(districts: ["bemowo"])

    expect(matching(offer)).to contain_exactly(subscription)
  end

  it "matches a district-only subscription to an offer covering that district" do
    offer = create(:offer, organization:, location_type: "districts", address_district: nil, districts: ["bemowo"], recipients: ["individuals"])
    subscription = subscription_for(districts: ["bemowo"])

    expect(matching(offer)).to contain_exactly(subscription)
  end

  it "skips a different district and a different offer type" do
    offer = create(:offer, organization:, location_type: "exact_address", address_district: "bemowo", districts: [], recipients: ["individuals"])
    subscription_for(districts: ["bielany"])
    subscription_for(districts: ["bemowo"], offer_type: "groups")

    expect(matching(offer)).to be_empty
  end

  it "still matches a category-only subscription" do
    offer = create(:offer, organization:, location_type: "online", address_district: nil, districts: [], recipients: ["individuals"])
    Decidim::Volunteering::OfferCategory.create!(offer:, offer_category: sport)
    subscription = subscription_for(categories: [sport])
    subscription_for(districts: ["bemowo"])

    expect(matching(offer)).to contain_exactly(subscription)
  end

  it "skips an unconfirmed subscription" do
    offer = create(:offer, organization:, location_type: "exact_address", address_district: "bemowo", districts: [], recipients: ["individuals"])
    subscription_for(districts: ["bemowo"], confirmed: false)

    expect(matching(offer)).to be_empty
  end

  it "matches an offer with neither a district nor a category to nobody" do
    offer = create(:offer, organization:, location_type: "online", address_district: nil, districts: [], recipients: ["individuals"])
    subscription_for(districts: ["bemowo"])

    expect(matching(offer)).to be_empty
  end

  it "uses the districts and categories from before an edit when they are passed in" do
    offer = create(:offer, organization:, location_type: "exact_address", address_district: "bielany", districts: [], recipients: ["individuals"])
    bemowo = subscription_for(districts: ["bemowo"])
    bielany = subscription_for(districts: ["bielany"])

    expect(matching(offer, districts: ["bemowo"], category_ids: [], offer_type: "individuals")).to contain_exactly(bemowo)
    expect(matching(offer)).to contain_exactly(bielany)
  end
end
