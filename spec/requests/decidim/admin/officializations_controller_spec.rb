# frozen_string_literal: true

require "rails_helper"
require "csv"
require "decidim/core/test/factories"

RSpec.describe Decidim::Admin::OfficializationsController do
  include Warden::Test::Helpers

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:other_organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:admin) { create(:user, :admin, :confirmed, :admin_terms_accepted, organization:) }
  let!(:volunteer) { participant("anna.volunteer@example.org", "vplat_volunteer", "Anna", "Wolontariusz") }
  let!(:organizer) { participant("jan.organizer@example.org", "vplat_organizer", "Jan", "Koordynator", blocked: true) }
  let!(:partner) { participant("maria.partner@example.org", "vplat_partner", "Maria", "Partner") }
  let!(:second_volunteer) { participant("zofia.volunteer@example.org", "vplat_volunteer", "Zofia", "Druga") }
  let!(:deleted_user) do
    participant("deleted.user@example.org", "vplat_volunteer", "Usuniety", "Uzytkownik").tap do |user|
      user.update!(deleted_at: Time.current)
    end
  end
  let!(:other_organization_user) do
    create(:user, :confirmed, organization: other_organization, email: "other.org@example.org", roles: ["vplat_volunteer"])
  end

  def participant(email, role, first_name, last_name, blocked: false)
    traits = [:confirmed]
    traits << :blocked if blocked
    create(:user, *traits, organization:, email:, roles: [role]).tap do |user|
      Decidim::Volunteering::Accounts::UserAdditionalData.create!(
        user:,
        organization:,
        first_name:,
        last_name:
      )
    end
  end

  def export(params = {})
    get "/pl/admin/officializations/export", params: params.reverse_merge(export_format: "csv")
  end

  def csv_body
    CSV.parse(response.body.delete_prefix("\uFEFF"), headers: true)
  end

  def exported_emails
    csv_body["Email"]
  end

  def listed_column(index)
    Nokogiri::HTML(response.body).css("#user-groups tbody tr").map do |row|
      row.css("td")[index].text.strip
    end
  end

  def listed_emails
    listed_column(0)
  end

  before do
    host! organization.host
    login_as admin, scope: :user
  end

  after { Warden.test_reset! }

  def visit_index(params = {})
    get "/pl/admin/officializations", params:
  end

  describe "GET index" do
    before do
      # The admin layout and menu icons look up compiled packs. The test suite has
      # no manifest, and this example only needs the participant table and the search field.
      manifest = Shakapacker.instance.manifest
      allow(manifest).to receive(:lookup!).and_return("/packs-test/stub.svg")
      allow(manifest).to receive(:lookup_pack_with_chunks!).and_return(["/packs-test/stub.js"])
    end

    it "renders the participant list" do
      visit_index

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(volunteer.email, organizer.email, partner.email, second_volunteer.email)
      expect(response.body).not_to include(deleted_user.email)
      expect(response.body).not_to include(other_organization_user.email)
    end

    it "keeps only the account matching the profile name" do
      visit_index(q: { email_or_additional_data_first_name_or_additional_data_last_name_cont: "Zofia" })

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(second_volunteer.email)
      expect(response.body).to include('value="Zofia"')
      expect(response.body).not_to include(volunteer.email)
      expect(response.body).not_to include(organizer.email)
      expect(response.body).not_to include(partner.email)
    end

    it "keeps only the account matching the email address" do
      visit_index(q: { email_or_additional_data_first_name_or_additional_data_last_name_cont: "zofia.volunteer@example.org" })

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(second_volunteer.email)
      expect(response.body).to include('value="zofia.volunteer@example.org"')
      expect(response.body).not_to include(volunteer.email)
      expect(response.body).not_to include(organizer.email)
      expect(response.body).not_to include(partner.email)
    end

    it "lists participants by email ascending when no sort is selected" do
      visit_index

      expect(listed_emails).to eq(
        [
          volunteer.email,
          organizer.email,
          partner.email,
          second_volunteer.email
        ]
      )
    end

    it "sorts the list by last name" do
      visit_index(q: { s: "additional_data_last_name asc" })

      expect(listed_column(2)).to eq(%w(Druga Koordynator Partner Wolontariusz))
    end

    it "sorts the list by first name descending" do
      visit_index(q: { s: "additional_data_first_name desc" })

      expect(listed_column(1)).to eq(%w(Zofia Maria Jan Anna))
    end

    it "sorts the list by email descending" do
      visit_index(q: { s: "email desc" })

      expect(listed_emails).to eq(
        [
          second_volunteer.email,
          partner.email,
          organizer.email,
          volunteer.email
        ]
      )
    end
  end

  it "downloads every non-admin participant, including partners, as CSV" do
    export

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/csv")
    expect(response.headers["Content-Disposition"]).to include("uzytkownicy_")
    expect(response.body).to start_with("\uFEFF")
    expect(exported_emails).to eq(
      [
        volunteer.email,
        organizer.email,
        partner.email,
        second_volunteer.email
      ]
    )
  end

  it "keeps only volunteers when the volunteer role filter is active" do
    export(q: { with_role: "vplat_volunteer" })

    expect(exported_emails).to contain_exactly(volunteer.email, second_volunteer.email)
  end

  it "keeps only organizers when the organizer role filter is active" do
    export(q: { with_role: "vplat_organizer" })

    expect(exported_emails).to eq([organizer.email])
  end

  it "applies the current search" do
    export(q: { email_or_additional_data_first_name_or_additional_data_last_name_cont: "Zofia" })

    expect(exported_emails).to eq([second_volunteer.email])
  end

  it "finds an account by email when the phrase is not a profile name" do
    export(q: { email_or_additional_data_first_name_or_additional_data_last_name_cont: "zofia.volunteer@example.org" })

    expect(exported_emails).to eq([second_volunteer.email])
  end

  it "applies the blocked-account filter" do
    export(q: { blocked_at_null: "false" })

    expect(exported_emails).to eq([organizer.email])
  end

  it "exports the full filtered set when a page parameter is present" do
    export(page: 2, per_page: 1)

    expect(exported_emails).to contain_exactly(
      volunteer.email,
      organizer.email,
      partner.email,
      second_volunteer.email
    )
  end

  it "sorts by the active table sort" do
    export(q: { s: "email desc" })

    expect(exported_emails.first).to eq(second_volunteer.email)
    expect(exported_emails.last).to eq(volunteer.email)
  end

  it "exports participants in last-name order" do
    export(q: { s: "additional_data_last_name asc" })

    expect(exported_emails).to eq(
      [
        second_volunteer.email,
        organizer.email,
        partner.email,
        volunteer.email
      ]
    )
  end

  it "downloads an Excel file" do
    export(export_format: "xlsx")

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")
    expect(response.headers["Content-Disposition"]).to include(".xlsx")
    expect(response.body).to start_with("PK")
  end

  it "rejects an unsupported format" do
    expect { export(export_format: "pdf") }.not_to change(Decidim::ActionLog, :count)

    expect(response).to have_http_status(:unprocessable_content)
  end

  it "records one admin-only action log entry for the export" do
    expect { export(q: { with_role: "vplat_volunteer" }) }.to change(Decidim::ActionLog, :count).by(1)

    log = Decidim::ActionLog.last
    expect(log.action).to eq("export_users")
    expect(log.resource).to eq(organization)
    expect(log.user).to eq(admin)
    expect(log.visibility).to eq("admin-only")
    expect(log.extra["export_format"]).to eq("csv")
    expect(log.extra["records_count"]).to eq(2)
    expect(log.extra["filters"]).to include("with_role" => "vplat_volunteer")
  end

  context "when the user cannot read participants" do
    let(:coordinator) { create(:user, :confirmed, :admin_terms_accepted, organization:, roles: ["vplat_organizer"]) }

    before { login_as coordinator, scope: :user }

    it "does not download the file" do
      expect { export }.not_to change(Decidim::ActionLog, :count)

      expect(response).not_to be_successful
      expect(response.media_type).not_to eq("text/csv")
    end
  end
end
