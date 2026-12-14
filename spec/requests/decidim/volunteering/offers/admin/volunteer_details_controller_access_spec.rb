# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"

# WUM-2828: the volunteer details page of an offer application showed personal data to a coordinator of any
# organization (no permission check). Found by e2e case TC-ZGL-120. Saving a note looked the note up by id only, so a
# coordinator could overwrite the note of an application of another organization (found in the review of WUM-2828).
RSpec.describe Decidim::Volunteering::Offers::Admin::VolunteerDetailsController do
  include Warden::Test::Helpers

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:institution) { create(:institution, :confirmed, organization:) }
  let(:other_institution) { create(:institution, :confirmed, organization:) }
  let(:offer) { create(:offer, organization:, institution:, status: :active, recipients: ["individuals"]) }
  let(:volunteer) do
    create(:user, :confirmed, organization:, roles: ["vplat_volunteer"]).tap do |user|
      Decidim::Volunteering::Accounts::UserAdditionalData.create!(user:, organization:, first_name: "Anna", last_name: "Poufna")
    end
  end
  let!(:application) do
    Decidim::Volunteering::Offers::OfferApplication.create!(
      offer:, user: volunteer, application_type: "individual", application_status: "accepted",
      first_name: "Anna", last_name: "Poufna"
    )
  end
  let(:path) { "/pl/admin/volunteering/offers/#{offer.id}/individual_applications/#{application.id}/volunteer_details" }

  def coordinator_of(an_institution)
    create(:user, :confirmed, :admin_terms_accepted, organization:, roles: ["vplat_organizer"]).tap do |user|
      Decidim::Volunteering::Accounts::UserAdditionalData.create!(
        user:, organization:, institution: an_institution, first_name: "Koordynator", last_name: "Testowy"
      )
    end
  end

  before do
    # rubocop:disable RSpec/AnyInstance -- no geocoding in tests; the test environment has no compiled assets, so the
    # page itself is not rendered and only the access is checked.
    allow_any_instance_of(Decidim::Volunteering::Offer).to receive(:geocode)
    allow_any_instance_of(described_class).to receive(:default_render) { |controller| controller.head(:ok) }
    # rubocop:enable RSpec/AnyInstance
    host! organization.host
  end

  after { Warden.test_reset! }

  it "opens the volunteer details for a coordinator of the offer's organization" do
    login_as coordinator_of(institution), scope: :user
    get path
    expect(response).to have_http_status(:ok)
  end

  it "denies the volunteer details to a coordinator of another organization" do
    login_as coordinator_of(other_institution), scope: :user
    get path
    expect(response).not_to have_http_status(:ok)
  end

  describe "updating a note" do
    let(:other_offer) { create(:offer, organization:, institution: other_institution, status: :active, recipients: ["individuals"]) }
    let(:other_application) do
      Decidim::Volunteering::Offers::OfferApplication.create!(
        offer: other_offer, user: volunteer, application_type: "individual", application_status: "accepted",
        first_name: "Anna", last_name: "Poufna"
      )
    end
    let!(:other_note) { Decidim::Volunteering::Offers::OfferApplicationNote.create!(application: other_application, note: "Notatka innej organizacji") }
    let!(:own_note) { Decidim::Volunteering::Offers::OfferApplicationNote.create!(application:, note: "Moja notatka") }
    let(:update_path) { "/pl/admin/volunteering/offers/#{offer.id}/individual_applications/#{application.id}/update_volunteer_note" }

    before { login_as coordinator_of(institution), scope: :user }

    it "updates the note of the application in the address" do
      patch update_path, params: { note_id: own_note.id, offer_application_note: { note: "Zmieniona" } }
      expect(own_note.reload.note).to eq("Zmieniona")
    end

    it "does not change a note of another organization's application given by id" do
      patch update_path, params: { note_id: other_note.id, offer_application_note: { note: "Nadpisana" } }
      expect(other_note.reload.note).to eq("Notatka innej organizacji")
    end
  end
end
