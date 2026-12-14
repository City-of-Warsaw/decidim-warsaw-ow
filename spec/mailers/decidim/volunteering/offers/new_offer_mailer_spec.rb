# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"

# WUM-2877: the text part used translation keys that do not exist. Development raises on a missing
# translation, the daily job rescues that error, and the queued alert is never mailed.
RSpec.describe Decidim::Volunteering::Offers::NewOfferMailer do
  around do |example|
    described_class.layout false
    example.run
  ensure
    described_class.layout "decidim/mailer"
  end

  before do
    # rubocop:disable RSpec/AnyInstance -- no geocoding in tests
    allow_any_instance_of(Decidim::Volunteering::Offer).to receive(:geocode)
    # rubocop:enable RSpec/AnyInstance
  end

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:offer) do
    create(
      :offer,
      organization:,
      title: { pl: "Oferta na Bemowie", en: "Offer in Bemowo" },
      recipients: ["individuals"]
    )
  end
  let(:subscriber) { Decidim::Volunteering::Offers::OfferSubscriber.create!(email: "alert@example.org") }
  let(:subscription) do
    Decidim::Volunteering::Offers::OfferSubscription.create!(
      offer_type: "individuals",
      districts: ["bemowo"],
      organization:,
      subscriber:,
      confirmed_at: Time.current
    )
  end

  it "renders the digest for a district alert without missing translations" do
    mail = described_class.send_daily_digest_to_subscriber(subscription, [offer])

    expect(mail.to).to eq(["alert@example.org"])
    expect(mail.text_part.body.decoded).to include("Oferta na Bemowie")
    expect(mail.text_part.body.decoded).not_to include("translation missing")
    expect(mail.html_part.body.decoded).to include("Oferta na Bemowie")
  end
end
