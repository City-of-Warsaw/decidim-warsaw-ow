# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"
require "decidim/volunteering/events/test/factories"

RSpec.describe Decidim::RestApi do
  # A non-UTC zone, as on production, so the UTC serialization is actually exercised
  let(:organization) { create(:organization, time_zone: "Europe/Warsaw") }
  let(:token) { Decidim::RestApi::ApiKey.generate_for!(issued_to: "Test").last }
  let(:utc_timestamp) { /\A\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ\z/ }

  before { host! organization.host }

  def api_get(path, params = {})
    get "/rest-api/v1/#{path}", params:, headers: { "Authorization" => "Bearer #{token}" }
    response.parsed_body
  end

  def create_category(name)
    Decidim::Volunteering::Offers::Category.create!(organization:, title: { "pl" => name, "en" => name })
  end

  describe "GET /offers" do
    let(:institution) { create(:institution, :confirmed, organization:) }
    let(:other_institution) { create(:institution, :confirmed, organization:) }
    let!(:first_offer) do
      create(:offer, organization:, institution:, status: "active", created_at: 2.days.ago,
                     title: { "pl" => "Bbb", "en" => "Aaa" })
    end
    let!(:second_offer) do
      create(:offer, organization:, institution: other_institution, status: "active", created_at: 1.day.ago,
                     title: { "pl" => "Aaa", "en" => "Bbb" })
    end

    it "sorts by newest first by default" do
      oldest_offer = create(:offer, organization:, institution:, status: "active", created_at: 3.days.ago)

      expect(api_get("offers")["dane"].pluck("id")).to eq([second_offer.id, first_offer.id, oldest_offer.id])
    end

    it "sorts by title in the requested locale" do
      expect(api_get("offers", sort_by: "title", sort_dir: "asc")["dane"].pluck("id")).to eq([second_offer.id, first_offer.id])
      expect(api_get("offers", sort_by: "title", sort_dir: "asc", locale: "en")["dane"].pluck("id")).to eq([first_offer.id, second_offer.id])
    end

    it "keeps all categories of an offer when filtering by category" do
      filtered = create_category("Filtered")
      other = create_category("Other")
      [filtered, other].each do |category|
        Decidim::Volunteering::OfferCategory.create!(offer: first_offer, offer_category: category)
      end

      data = api_get("offers", category: filtered.id)["dane"]

      expect(data.pluck("id")).to eq([first_offer.id])
      expect(data.first["kategorie"].pluck("id")).to contain_exactly(filtered.id, other.id)
    end

    it "returns translated fields as text in the requested locale" do
      category = create_category("Kategoria")
      category.update!(title: { "pl" => "Kategoria", "en" => "Category" })
      Decidim::Volunteering::OfferCategory.create!(offer: first_offer, offer_category: category)
      first_offer.update!(description: { "pl" => "Opis", "en" => "Description" })

      expect(api_get("offers/#{first_offer.id}").values_at("tytul", "opis")).to eq(%w(Bbb Opis))
      expect(api_get("offers/#{first_offer.id}")["kategorie"].first["nazwa"]).to eq("Kategoria")

      offer = api_get("offers/#{first_offer.id}", locale: "en")
      expect(offer.values_at("tytul", "opis")).to eq(%w(Aaa Description))
      expect(offer["kategorie"].first["nazwa"]).to eq("Category")
      expect(api_get("offers", locale: "en")["dane"].pluck("tytul")).to contain_exactly("Aaa", "Bbb")
    end

    it "falls back to the Polish text when the requested translation is empty" do
      first_offer.update!(description: { "pl" => "Opis", "en" => "" })

      expect(api_get("offers/#{first_offer.id}", locale: "en")["opis"]).to eq("Opis")
    end

    it "rejects an unknown locale also for a single offer" do
      expect(api_get("offers/#{first_offer.id}", locale: "de")).to match("bledy" => { "locale" => [a_string_starting_with("must be one of: pl, en")] })
      expect(response).to have_http_status(:unprocessable_content)
    end

    it "filters by organizer" do
      expect(api_get("offers", organizer_id: other_institution.id)["dane"].pluck("id")).to eq([second_offer.id])
    end

    it "returns timestamps in UTC" do
      offer = api_get("offers/#{first_offer.id}")

      expect(offer.values_at("widoczny_od", "widoczny_do", "data_utworzenia")).to all(match(utc_timestamp))
      expect(offer.keys).to eq(%w(id tytul opis typ_oferty odbiorcy kategorie organizator lokalizacja url widoczny_od widoczny_do data_utworzenia))
    end
  end

  describe "GET /events" do
    let!(:active_event) { create(:event, :active, organization:) }
    let!(:cancelled_event) { create(:event, :cancelled, organization:) }

    it "excludes events that are not active" do
      expect(api_get("events")["dane"].pluck("id")).to eq([active_event.id])
    end

    it "returns translated fields as text in the requested locale" do
      active_event.update!(title: { "pl" => "Wydarzenie", "en" => "Event" }, description: { "pl" => "Opis", "en" => "Description" })

      expect(api_get("events")["dane"].first.values_at("tytul", "opis")).to eq(%w(Wydarzenie Opis))
      expect(api_get("events/#{active_event.id}", locale: "en").values_at("tytul", "opis")).to eq(%w(Event Description))
    end

    it "returns not found for an event that is not active" do
      api_get("events/#{cancelled_event.id}")

      expect(response).to have_http_status(:not_found)
    end

    it "returns timestamps in UTC" do
      event = api_get("events/#{active_event.id}")

      expect(event.values_at("data_rozpoczecia_wydarzenia", "data_zakonczenia_wydarzenia", "data_rozpoczecia_rejestracji",
                             "data_zakonczenia_rejestracji", "data_utworzenia")).to all(match(utc_timestamp))
    end
  end

  describe "GET /organizations/:id" do
    let!(:previously_verified_institution) { create(:institution, :requires_validation, :verified, organization:) }
    let!(:confirmed_institution) { create(:institution, :confirmed, organization:) }

    it "returns the requested organizer" do
      expect(api_get("organizations/#{confirmed_institution.id}")["id"]).to eq(confirmed_institution.id)
      expect(api_get("organizations/#{previously_verified_institution.id}")["id"]).to eq(previously_verified_institution.id)
    end

    it "returns not found for an unknown id" do
      expect(api_get("organizations/0")).to eq("status" => 404, "komunikat" => "Not Found")
      expect(response).to have_http_status(:not_found)
    end

    it "returns the field names used in the admin panel" do
      listing = api_get("organizations")

      expect(listing.keys).to eq(%w(dane metadane))
      expect(listing["metadane"].keys).to eq(%w(strona rozmiar_strony nastepna_strona poprzednia_strona liczba_stron liczba_wynikow))
      expect(listing["dane"].first.keys).to eq(
        %w(id nazwa skrocona_nazwa opis forma_prawna oddzial nip krs regon url adres kontakt zweryfikowano data_utworzenia)
      )
      expect(listing["dane"].first["adres"].keys).to eq(%w(ulica numer_budynku numer_lokalu miejscowosc kod_pocztowy))
      expect(listing["dane"].first["kontakt"].keys).to eq(%w(email_kontaktowy telefon_kontaktowy strona_internetowa))
    end

    it "returns the description as text in the requested locale" do
      confirmed_institution.update!(description: { "pl" => "Opis", "en" => "Description" })

      expect(api_get("organizations/#{confirmed_institution.id}")["opis"]).to eq("Opis")
      expect(api_get("organizations/#{confirmed_institution.id}", locale: "en")["opis"]).to eq("Description")
      expect(api_get("organizations", locale: "de")).to match("bledy" => { "locale" => [a_string_starting_with("must be one of: pl, en")] })
    end

    it "returns not found for an organizer that is not verified" do
      draft = create(:institution, :draft, organization:)

      api_get("organizations/#{draft.id}")

      expect(response).to have_http_status(:not_found)
    end

    it "returns timestamps in UTC" do
      organizer = api_get("organizations/#{previously_verified_institution.id}")

      expect(organizer.values_at("zweryfikowano", "data_utworzenia")).to all(match(utc_timestamp))
    end
  end
end
