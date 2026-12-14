# frozen_string_literal: true

require "rails_helper"
require "csv"
require "zip"
require "decidim/core/test/factories"

RSpec.describe Decidim::Admin::Officializations::UsersExportService do
  include ActiveSupport::Testing::TimeHelpers

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:blocked_at) { Time.zone.parse("2026-03-15 14:05") }
  let(:created_at) { Time.zone.parse("2025-11-02 09:15") }
  let(:volunteer) do
    create(
      :user,
      :confirmed,
      organization:,
      email: "anna.volunteer@example.org",
      roles: ["vplat_volunteer"],
      blocked_at:,
      created_at:
    ).tap do |user|
      Decidim::Volunteering::Accounts::UserAdditionalData.create!(
        user:,
        organization:,
        first_name: "Anna",
        last_name: "Nowak",
        mfa_enabled: true
      )
      user.reload
    end
  end

  around do |example|
    I18n.with_locale(:pl) { example.run }
  end

  def export(users, format: "csv")
    described_class.new(users:, format:).call
  end

  def csv_table(users)
    CSV.parse(export(users)[:content], headers: true)
  end

  it "exports the participants table columns" do
    table = csv_table([volunteer])

    expect(table.headers).to eq(
      ["Email", "Imię", "Nazwisko", "Rola", "Data zablokowania", "Utworzono", "Status MFA"]
    )
    expect(table[0].fields).to eq(
      [
        "anna.volunteer@example.org",
        "Anna",
        "Nowak",
        "Wolontariusz",
        I18n.l(blocked_at, format: :short),
        I18n.l(created_at, format: :short),
        "Włączone"
      ]
    )
  end

  it "leaves the block date empty when the account is not blocked" do
    volunteer.update!(blocked_at: nil)

    expect(csv_table([volunteer])[0]["Data zablokowania"]).to be_nil
  end

  it "leaves the role empty when the user has no role" do
    volunteer.update!(roles: [])

    expect(csv_table([volunteer])[0]["Rola"]).to be_nil
  end

  it "reports MFA as disabled when the user has no additional data" do
    user = create(:user, :confirmed, organization:, email: "plain@example.org", roles: [])

    row = csv_table([user])[0]
    expect(row["Imię"]).to be_nil
    expect(row["Nazwisko"]).to be_nil
    expect(row["Status MFA"]).to eq("Wyłączone")
  end

  it "builds an Excel file named with the export timestamp" do
    travel_to(Time.zone.parse("2026-12-01 16:22:03")) do
      result = export([volunteer], format: "xlsx")

      expect(result[:filename]).to eq("uzytkownicy_20261201_162203.xlsx")
      expect(result[:content_type]).to eq("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")

      Zip::File.open_buffer(StringIO.new(result[:content])) do |zip|
        worksheet = zip.read("xl/worksheets/sheet1.xml")
        expect(worksheet).to include("anna.volunteer@example.org")
        expect(worksheet).to include("Wolontariusz")
      end
    end
  end
end
