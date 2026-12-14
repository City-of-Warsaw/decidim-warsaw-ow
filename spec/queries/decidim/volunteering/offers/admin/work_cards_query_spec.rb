# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"

# WUM-2842: the work cards search found nobody, because new work cards reference the volunteer through the
# application (WUM-2468) and decidim_user_id is empty, while the search joined the volunteer's data by decidim_user_id.
RSpec.describe Decidim::Volunteering::Offers::Admin::WorkCardsQuery do
  def work_card_for(first_name, last_name, with_user_id: false)
    user = create(:user, :confirmed, organization:)
    Decidim::Volunteering::Accounts::UserAdditionalData.create!(user:, organization:, first_name:, last_name:)
    application = Decidim::Volunteering::Offers::OfferApplication.create!(
      offer:, user:, application_type: "individual", application_status: "accepted", first_name:, last_name:
    )
    Decidim::Volunteering::WorkCard.create!(offer:, application:, user: (user if with_user_id))
  end

  def search(term)
    described_class.new(offer, ActionController::Parameters.new(search: term)).query.to_a
  end

  before do
    # rubocop:disable RSpec/AnyInstance -- no geocoding in tests
    allow_any_instance_of(Decidim::Volunteering::Offer).to receive(:geocode)
    # rubocop:enable RSpec/AnyInstance
  end

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:offer) { create(:offer, organization:, status: :active) }
  let!(:anna) { work_card_for("Anna", "Kowalska") }
  let!(:jan) { work_card_for("Jan", "Nowak") }
  let!(:legacy) { work_card_for("Ewa", "Stara", with_user_id: true) }

  it "finds a work card by the volunteer's first name" do
    expect(search("anna")).to eq([anna])
  end

  it "finds a work card by the volunteer's last name" do
    expect(search("Nowak")).to eq([jan])
  end

  it "still finds work cards that reference the user directly" do
    expect(search("Stara")).to eq([legacy])
  end

  it "returns nothing for an unknown name and everything without a term" do
    expect(search("Zzz")).to be_empty
    expect(search("")).to contain_exactly(anna, jan, legacy)
  end
end
