# frozen_string_literal: true

require "rails_helper"
require "csv"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"

RSpec.describe Decidim::Volunteering::Institutions::Admin::InstitutionsController do
  include Warden::Test::Helpers

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:other_organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:admin) { create(:user, :admin, :confirmed, :admin_terms_accepted, organization:) }
  let!(:main_institution) { create(:institution, :confirmed, organization:, name: "Fundacja Alfa", short_name: "Alfa", is_branch: false) }
  let!(:branch) { create(:institution, organization:, name: "Placowka Beta", short_name: "Beta", is_branch: true, status: :new) }
  let!(:draft) { create(:institution, :draft, organization:, name: "Wersja robocza") }
  let!(:removed) { create(:institution, :deleted, organization:, name: "Usunieta organizacja") }
  let!(:other_organization_institution) { create(:institution, :confirmed, organization: other_organization, name: "Obca organizacja") }

  def export(params = {})
    get "/pl/admin/volunteering/institutions/export", params: params.reverse_merge(export_format: "csv")
  end

  def exported_names
    CSV.parse(response.body.delete_prefix("\uFEFF"), headers: true)["Nazwa"]
  end

  before do
    host! organization.host
    login_as admin, scope: :user
  end

  after { Warden.test_reset! }

  it "downloads active organizations of the current organization as CSV" do
    export

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/csv")
    expect(response.headers["Content-Disposition"]).to include("organizacje_")
    expect(response.body).to start_with("\uFEFF")
    expect(exported_names).to contain_exactly(main_institution.name, branch.name)
  end

  it "keeps only records matching the search" do
    export(q: { name_or_description_cont: "Beta" })

    expect(exported_names).to eq([branch.name])
  end

  it "keeps only records matching the status filter" do
    export(q: { status_eq: "confirmed" })

    expect(exported_names).to eq([main_institution.name])
  end

  it "keeps only branches when the branch filter is active" do
    export(q: { is_branch_eq: "true" })

    expect(exported_names).to eq([branch.name])
  end

  it "exports the full filtered set when a page parameter is present" do
    export(page: 2, per_page: 1)

    expect(exported_names).to contain_exactly(main_institution.name, branch.name)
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
    expect { export(q: { status_eq: "confirmed" }) }.to change(Decidim::ActionLog, :count).by(1)

    log = Decidim::ActionLog.last
    expect(log.action).to eq("export_institutions")
    expect(log.resource).to eq(organization)
    expect(log.user).to eq(admin)
    expect(log.visibility).to eq("admin-only")
    expect(log.extra["export_format"]).to eq("csv")
    expect(log.extra["records_count"]).to eq(1)
    expect(log.extra["filters"]).to include("status_eq" => "confirmed")
  end

  context "when the user is a coordinator of one organization" do
    let(:coordinator) do
      create(:user, :confirmed, :admin_terms_accepted, organization:, roles: ["vplat_organizer"]).tap do |user|
        Decidim::Volunteering::Accounts::UserAdditionalData.create!(
          user:,
          organization:,
          institution: main_institution,
          first_name: "Jan",
          last_name: "Kowalski"
        )
      end
    end

    before { login_as coordinator, scope: :user }

    it "does not download the file" do
      expect { export }.not_to change(Decidim::ActionLog, :count)

      expect(response).to redirect_to(decidim_admin_volunteering_institutions.institution_path(main_institution))
      expect(response.media_type).not_to eq("text/csv")
    end
  end
end
