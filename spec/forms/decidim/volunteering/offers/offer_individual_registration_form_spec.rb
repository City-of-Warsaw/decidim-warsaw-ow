# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"

# WUM-2872: comparing a missing age with the offer limit raised ArgumentError, and a failed submit
# dropped the identity document copied from the profile.
RSpec.describe Decidim::Volunteering::Offers::OfferIndividualRegistrationForm do
  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:offer) do
    create(:offer, organization:, status: :active, recipients: ["individuals"], volunteer_age: 18)
  end
  let(:user) do
    create(:user, :confirmed, organization:, roles: ["vplat_volunteer"]).tap do |record|
      Decidim::Volunteering::Accounts::UserAdditionalData.create!(
        user: record, organization:, is_adult: false, first_name: "Jan", last_name: "Nowak"
      )
    end
  end
  let(:form) { described_class.new(offer_id: offer.id).with_context(current_user: user) }

  before do
    # rubocop:disable RSpec/AnyInstance -- offer creation geocodes the address and this example has no geocoder
    allow_any_instance_of(Decidim::Volunteering::Offer).to receive(:geocode)
    # rubocop:enable RSpec/AnyInstance
  end

  it "reports the age limit when the birth date is missing" do
    expect { form.validate_age }.not_to raise_error
    expect(form.errors[:birth_date].join).to include("18")
  end

  it "accepts a volunteer who meets the offer age" do
    user.reload.additional_data.update!(birth_date: 30.years.ago.to_date)

    form.validate_age

    expect(form.errors[:birth_date]).to be_empty
  end

  it "restores the identity document and birth date from the profile" do
    user.reload.additional_data.update!(pesel: "44051401359", birth_date: Date.new(2010, 1, 2), passport_number: nil, residence_card_number: nil)
    form.pesel = nil
    form.residence_card_number = "X"
    form.birth_date = nil

    form.restore_identity_from_profile

    expect(form.pesel).to eq("44051401359")
    expect(form.residence_card_number).to be_nil
    expect(form.birth_date).to eq(Date.new(2010, 1, 2))
  end
end
