# frozen_string_literal: true

require "rails_helper"
require "csv"
require "zip"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"

RSpec.describe Decidim::Volunteering::Offers::Admin::OffersExportService do
  include ActiveSupport::Testing::TimeHelpers

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:institution) { create(:institution, :confirmed, organization:, name: "Fundacja Alfa", short_name: "Alfa") }
  let(:created_at) { Time.zone.parse("2026-03-01 09:30") }
  let(:visibility_end_date) { Time.zone.parse("2026-12-31 18:00") }
  let(:education) { create_category("Edukacja", "Education") }
  let(:sport) { create_category("Sport", "Sport") }
  let(:group_offer) do
    create(
      :offer,
      organization:,
      institution:,
      status: "active",
      title: { "pl" => "Oferta grupowa", "en" => "Group offer" },
      recipients: ["family_groups"],
      offer_types: ["permanent"],
      registration_method: "decidim_form",
      location_type: "districts",
      districts: %w(mokotov wola),
      address_district: nil,
      volunteer_age: 18,
      group_min_size: 5,
      group_max_size: 20,
      visits: 7,
      visibility_end_date:,
      created_at:
    ).tap { |offer| offer.categories << [education, sport] }
  end

  around do |example|
    I18n.with_locale(:pl) { example.run }
  end

  prepend_before do
    # rubocop:disable RSpec/AnyInstance -- the geocoder is not available in the test environment
    allow_any_instance_of(Decidim::Volunteering::Offer).to receive(:geocode)
    # rubocop:enable RSpec/AnyInstance
  end

  def export(offers, format: "csv")
    described_class.new(offers:, format:).call
  end

  def csv_table(offers)
    CSV.parse(export(offers)[:content], headers: true)
  end

  def create_category(title_pl, title_en)
    Decidim::Volunteering::Offers::Category.create!(
      organization:,
      title: { "pl" => title_pl, "en" => title_en },
      category_name: title_pl.parameterize
    )
  end

  it "exports the offers table columns and the file-only detail columns" do
    row = csv_table([group_offer])[0]

    expect(csv_table([group_offer]).headers).to eq(
      [
        "Nazwa oferty",
        "Organizator",
        "Utworzono",
        "Data zakoń.",
        "Typ oferty",
        "Sposób zapisu",
        "Wyświetl.",
        "Status oferty",
        "Typ adresatów",
        "Tematy ofert",
        "Dzielnice",
        "Typ zaangażowania",
        "Forma udziału",
        "Wymagany wiek",
        "Minimalna ilość osób w grupie",
        "Maksymalna ilość osób w grupie"
      ]
    )
    expect(row.fields).to eq(
      [
        "Oferta grupowa",
        "Alfa",
        I18n.l(created_at, format: :short),
        I18n.l(visibility_end_date, format: :short),
        "Dla grup",
        "Przez portal",
        "7",
        "Oferta opublikowana",
        "Dla rodzin",
        "Edukacja, Sport",
        "Mokotów, Wola",
        "Wolontariat stały",
        "Na miejscu",
        "Co najmniej 18 lat",
        "5",
        "20"
      ]
    )
  end

  it "leaves the group size columns empty for an individual offer" do
    individual = create(
      :offer,
      organization:,
      institution:,
      status: "active",
      recipients: ["individuals"],
      offer_types: ["once"],
      location_type: "online",
      volunteer_age: 13,
      visits: 1
    )

    row = csv_table([individual])[0]

    expect(row["Typ oferty"]).to eq("Dla osób indywidualnych")
    expect(row["Typ adresatów"]).to eq("Indywidualnie")
    expect(row["Typ zaangażowania"]).to eq("Wolontariat jednorazowy")
    expect(row["Forma udziału"]).to eq("Zdalnie")
    expect(row["Wymagany wiek"]).to eq("Co najmniej 13 lat")
    expect(row["Minimalna ilość osób w grupie"]).to be_nil
    expect(row["Maksymalna ilość osób w grupie"]).to be_nil
  end

  it "uses the revision values shown on the offers list" do
    offer = create(
      :offer,
      organization:,
      institution:,
      status: "active",
      title: { "pl" => "Oferta glowna", "en" => "Main offer" },
      registration_method: "decidim_form",
      recipients: ["individuals"],
      location_type: "online"
    )
    create(
      :offer,
      organization:,
      institution:,
      status: "revision",
      title: { "pl" => "Oferta po zmianie", "en" => "Changed offer" },
      registration_method: "email",
      recipients: ["scholar_groups"],
      location_type: "away",
      decidim_volunteering_offer_parent_id: offer.id
    )

    row = csv_table([offer.reload])[0]

    expect(row["Nazwa oferty"]).to eq("Oferta po zmianie")
    expect(row["Sposób zapisu"]).to eq("Przez e-mail")
    expect(row["Typ oferty"]).to eq("Dla grup")
    expect(row["Typ adresatów"]).to eq("Dla szkół")
    expect(row["Forma udziału"]).to eq("Wyjazd poza Warszawę")
  end

  it "marks empty draft fields the same way as the offers table" do
    draft = create(
      :offer,
      organization:,
      institution:,
      status: "draft",
      title: { "pl" => "", "en" => "" },
      visibility_end_date: nil,
      registration_method: nil,
      recipients: [],
      offer_types: [],
      location_type: nil,
      volunteer_age: nil
    )

    row = csv_table([draft])[0]

    expect(row["Nazwa oferty"]).to eq("brak")
    expect(row["Data zakoń."]).to eq("brak")
    expect(row["Sposób zapisu"]).to eq("brak")
    expect(row["Typ oferty"]).to eq("brak")
    expect(row["Tematy ofert"]).to eq("brak")
  end

  it "builds an Excel file named with the export timestamp" do
    travel_to(Time.zone.parse("2026-12-02 10:15:04")) do
      result = export([group_offer], format: "xlsx")

      expect(result[:filename]).to eq("oferty_20261202_101504.xlsx")
      expect(result[:content_type]).to eq("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")

      Zip::File.open_buffer(StringIO.new(result[:content])) do |zip|
        worksheet = zip.read("xl/worksheets/sheet1.xml")
        expect(worksheet).to include("Oferta grupowa")
        expect(worksheet).to include("Edukacja")
      end
    end
  end
end
