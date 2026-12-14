# frozen_string_literal: true

require "rails_helper"
require "csv"
require "zip"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"

RSpec.describe Decidim::Volunteering::Institutions::Admin::InstitutionsExportService do
  include ActiveSupport::Testing::TimeHelpers

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:verification_date) { Time.zone.parse("2026-03-15 14:05") }
  let(:created_at) { Time.zone.parse("2025-11-02 09:15") }
  let(:branch) do
    create(
      :institution,
      :confirmed,
      organization:,
      name: "Placowka Testowa",
      short_name: "PT",
      regon: "123456789",
      is_branch: true,
      verification_date:,
      created_at:
    )
  end

  around do |example|
    I18n.with_locale(:pl) { example.run }
  end

  def export(institutions, format: "csv")
    described_class.new(institutions:, format:).call
  end

  def csv_table(institutions)
    CSV.parse(export(institutions)[:content], headers: true)
  end

  it "exports the organizations table columns" do
    table = csv_table([branch])

    expect(table.headers).to eq(
      ["Nazwa", "Skrócona nazwa", "REGON", "Typ", "Status", "Ostatnia weryfikacja", "Data utworzenia"]
    )
    expect(table[0].fields).to eq(
      [
        "Placowka Testowa",
        "PT",
        "123456789",
        "Placówka",
        I18n.t(branch.status, scope: "activemodel.attributes.institution.status_options"),
        I18n.l(verification_date, format: :decidim_short),
        I18n.l(created_at, format: :decidim_short)
      ]
    )
  end

  it "labels a non-branch record as the main organization" do
    main_institution = create(:institution, :confirmed, organization:, name: "Organizacja Glowna", is_branch: false)

    expect(csv_table([main_institution])[0]["Typ"]).to eq("Organizacja główna")
  end

  it "uses the never-verified label when the verification date is empty" do
    branch.update!(verification_date: nil)

    expect(csv_table([branch])[0]["Ostatnia weryfikacja"]).to eq("Nie zweryfikowano")
  end

  it "builds an Excel file named with the export timestamp" do
    travel_to(Time.zone.parse("2026-12-01 16:22:03")) do
      result = export([branch], format: "xlsx")

      expect(result[:filename]).to eq("organizacje_20261201_162203.xlsx")
      expect(result[:content_type]).to eq("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")

      Zip::File.open_buffer(StringIO.new(result[:content])) do |zip|
        worksheet = zip.read("xl/worksheets/sheet1.xml")
        expect(worksheet).to include("Placowka Testowa")
        expect(worksheet).to include("123456789")
      end
    end
  end
end
