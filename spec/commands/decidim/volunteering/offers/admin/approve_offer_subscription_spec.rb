# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"

# WUM-2877: approving an offer in a district must queue the district-only alert, and the daily digest must mail it.
RSpec.describe Decidim::Volunteering::Offers::Admin::ApproveOffer do
  before do
    # rubocop:disable RSpec/AnyInstance -- no geocoding in tests
    allow_any_instance_of(Decidim::Volunteering::Offer).to receive(:geocode)
    # rubocop:enable RSpec/AnyInstance
  end

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:institution) { create(:institution, :confirmed, organization:) }
  let(:admin) { create(:user, :admin, :confirmed, organization:) }
  let(:offer) do
    create(
      :offer,
      organization:,
      institution:,
      status: :verifying,
      location_type: "exact_address",
      address_district: "bemowo",
      districts: [],
      recipients: ["individuals"],
      title: { pl: "Oferta na Bemowie", en: "Offer in Bemowo" },
      visibility_end_date: 1.month.from_now
    )
  end

  def subscription_for(districts:)
    subscriber = Decidim::Volunteering::Offers::OfferSubscriber.create!(email: "alert-#{SecureRandom.hex(4)}@example.org")
    Decidim::Volunteering::Offers::OfferSubscription.create!(
      offer_type: "individuals",
      districts:,
      organization:,
      subscriber:,
      confirmed_at: Time.current
    )
  end

  it "queues the district-only subscription and the daily digest mails the offer" do
    matching = subscription_for(districts: ["bemowo"])
    subscription_for(districts: ["bielany"])

    events = described_class.call(double(admin_note: nil), nil, offer, admin)
    expect(events).to have_key(:ok)

    queued = Decidim::Volunteering::Offers::PendingOfferNotification.where(offer:)
    expect(queued.map(&:subscription)).to contain_exactly(matching)

    # The shared mail layout reads the webpack manifest, which this suite does not compile.
    mail = instance_double(ActionMailer::MessageDelivery, deliver_now: true)
    expect(Decidim::Volunteering::Offers::NewOfferMailer).to receive(:send_daily_digest_to_subscriber) do |subscription, offers|
      expect(subscription).to eq(matching)
      expect(offers.map(&:id)).to contain_exactly(offer.id)
      mail
    end

    Decidim::Volunteering::Offers::DailyOfferSubscriptionDigestJob.perform_now
    expect(Decidim::Volunteering::Offers::PendingOfferNotification.where(offer:)).to be_empty
  end
end
