# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"

# WUM-2872: a minor who completes the profile during registration was sent to the application form.
# The age check lived only on the join button, and the profile completeness check never ran.
RSpec.describe Decidim::Volunteering::Offers::RegistrationsController do
  include Warden::Test::Helpers

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:institution) { create(:institution, organization:) }
  let(:offer) do
    create(:offer, organization:, institution:, status: :active, recipients: ["individuals"],
                   volunteer_age: 18, registration_method: "decidim_form",
                   visibility_start_date: Date.yesterday, visibility_end_date: Date.tomorrow)
  end
  let(:path) { "/pl/oferty/#{offer.id}/rejestracja" }

  def volunteer(birth_date:, adult:)
    create(:user, :confirmed, organization:, roles: ["vplat_volunteer"]).tap do |user|
      Decidim::Volunteering::Accounts::UserAdditionalData.create!(
        user:, organization:, is_adult: adult, first_name: "Jan", last_name: "Nowak", birth_date:
      )
    end
  end

  def complete_profile(user, birth_date:)
    user.reload.additional_data.update!(
      birth_date:, street_name: "Marszalkowska", building_no: "10", postal_code: "00001",
      phone_number: "501234567", city: "Warszawa", passport_number: "AB123456"
    )
  end

  before do
    # rubocop:disable RSpec/AnyInstance -- the test environment has no compiled assets, and geocoding has no service
    allow_any_instance_of(Decidim::Volunteering::Offer).to receive(:geocode)
    allow_any_instance_of(Decidim::Volunteering::Offers::OfferIndividualRegistrationForm).to receive(:populate)
    # The registration template needs compiled assets, which the test environment does not have.
    allow_any_instance_of(described_class).to receive(:render) { |controller, *_args, **_kwargs| controller.head(:ok) }
    # rubocop:enable RSpec/AnyInstance
    host! organization.host
  end

  after { Warden.test_reset! }

  it "opens the form for an adult volunteer" do
    user = volunteer(birth_date: 30.years.ago.to_date, adult: true)
    complete_profile(user, birth_date: 30.years.ago.to_date)
    login_as user, scope: :user

    get path

    expect(response).to have_http_status(:ok)
  end

  it "sends a minor with a complete profile back to the offer" do
    user = volunteer(birth_date: 15.years.ago.to_date, adult: false)
    complete_profile(user, birth_date: 15.years.ago.to_date)
    login_as user, scope: :user

    get path

    expect(response).to redirect_to(%r{/pl/oferty/#{offer.id}\z})
    expect(flash[:alert]).to include(I18n.t("decidim.volunteering.offers.registration_modal.minimum_age.title", locale: :pl))
  end

  it "does not create an application when a minor posts the form" do
    user = volunteer(birth_date: 15.years.ago.to_date, adult: false)
    complete_profile(user, birth_date: 15.years.ago.to_date)
    login_as user, scope: :user

    expect { post path }.not_to change(Decidim::Volunteering::Offers::OfferApplication, :count)
    expect(response).to redirect_to(%r{/pl/oferty/#{offer.id}\z})
  end

  it "sends a volunteer with an incomplete profile to the account page" do
    user = volunteer(birth_date: nil, adult: true)
    login_as user, scope: :user

    get path

    expect(response).to redirect_to(%r{/account})
    expect(response).not_to redirect_to(%r{/pl/oferty/#{offer.id}/rejestracja})
  end
end
