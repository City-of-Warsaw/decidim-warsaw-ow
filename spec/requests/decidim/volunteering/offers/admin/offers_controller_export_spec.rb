# frozen_string_literal: true

require "rails_helper"
require "csv"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"

RSpec.describe Decidim::Volunteering::Offers::Admin::OffersController do
  include Warden::Test::Helpers

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:other_organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:admin) { create(:user, :admin, :confirmed, :admin_terms_accepted, organization:) }
  let(:institution) { create(:institution, :confirmed, organization:, name: "Fundacja Alfa", short_name: "Alfa") }
  let(:other_institution) { create(:institution, :confirmed, organization:, name: "Fundacja Beta", short_name: "Beta") }
  let!(:alfa) do
    create(
      :offer,
      organization:,
      institution:,
      status: "active",
      title: { "pl" => "Oferta Alfa", "en" => "Offer Alfa" },
      registration_method: "decidim_form",
      recipients: ["individuals"]
    )
  end
  let!(:beta) do
    create(
      :offer,
      organization:,
      institution: other_institution,
      status: "draft",
      title: { "pl" => "Oferta Beta", "en" => "Offer Beta" },
      registration_method: "email",
      recipients: ["family_groups"]
    )
  end
  let!(:archived) do
    create(
      :offer,
      organization:,
      institution:,
      status: "archived",
      title: { "pl" => "Oferta archiwum", "en" => "Archived offer" }
    )
  end
  let!(:deleted_offer) do
    create(
      :offer,
      organization:,
      institution:,
      status: "deleted",
      title: { "pl" => "Oferta kosz", "en" => "Trash offer" }
    )
  end
  let!(:foreign_offer) do
    create(
      :offer,
      organization: other_organization,
      title: { "pl" => "Oferta obca", "en" => "Foreign offer" },
      status: "active"
    )
  end

  def export(params = {})
    get "/pl/admin/volunteering/offers/export", params: params.reverse_merge(export_format: "csv")
  end

  def exported_titles
    CSV.parse(response.body.delete_prefix("\uFEFF"), headers: true)["Nazwa oferty"]
  end

  prepend_before do
    # rubocop:disable RSpec/AnyInstance -- the geocoder is not available in the test environment
    allow_any_instance_of(Decidim::Volunteering::Offer).to receive(:geocode)
    # rubocop:enable RSpec/AnyInstance
  end

  before do
    host! organization.host
    login_as admin, scope: :user
  end

  after { Warden.test_reset! }

  it "downloads the active offers of the current organization as CSV" do
    export

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/csv")
    expect(response.headers["Content-Disposition"]).to include("oferty_")
    expect(response.body).to start_with("\uFEFF")
    expect(exported_titles).to contain_exactly("Oferta Alfa", "Oferta Beta")
    expect(exported_titles).not_to include(archived.title["pl"], deleted_offer.title["pl"], foreign_offer.title["pl"])
  end

  it "keeps only records matching the search" do
    export(q: { title_or_description_cont: "Beta" })

    expect(exported_titles).to eq(["Oferta Beta"])
  end

  it "keeps only records matching the status filter, including grouped verification statuses" do
    verifying = create(:offer, organization:, institution:, status: "verifying", title: { "pl" => "Weryfikacja", "en" => "Verifying" })
    published = create(:offer, organization:, institution:, status: "published_verifying", title: { "pl" => "Weryfikacja publikacji", "en" => "Published verifying" })

    export(q: { status_eq: "verifying" })

    expect(exported_titles).to contain_exactly(translated_title(verifying), translated_title(published))
  end

  it "keeps offers whose revision matches the registration method filter" do
    create(
      :offer,
      organization:,
      institution:,
      status: "revision",
      title: alfa.title,
      registration_method: "external",
      decidim_volunteering_offer_parent_id: alfa.id
    )

    export(q: { registration_method_eq: "external" })

    expect(exported_titles).to eq(["Oferta Alfa"])
  end

  it "keeps only records of the selected organizer" do
    export(q: { decidim_volunteering_institution_id_eq: other_institution.id })

    expect(exported_titles).to eq(["Oferta Beta"])
  end

  it "keeps only records created inside the selected date range" do
    alfa.update!(created_at: Time.zone.parse("2024-01-15 10:00"))
    beta.update!(created_at: Time.zone.parse("2026-06-01 10:00"))

    export(q: { created_at_dtgteq: "2026-01-01 00:00" })

    expect(exported_titles).to eq(["Oferta Beta"])
  end

  it "exports the full filtered set when a page parameter is present" do
    export(page: 2, per_page: 1)

    expect(exported_titles).to contain_exactly("Oferta Alfa", "Oferta Beta")
  end

  it "downloads an Excel file" do
    export(export_format: "xlsx")

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")
    expect(response.headers["Content-Disposition"]).to include(".xlsx")
    expect(response.body).to start_with("PK")
  end

  it "rejects an unsupported format" do
    export(export_format: "pdf")

    expect(response).to have_http_status(:unprocessable_content)
  end

  it "records one admin-only action log entry for the export" do
    expect { export(q: { status_eq: "active" }) }.to change(Decidim::ActionLog, :count).by(1)

    log = Decidim::ActionLog.last
    expect(log.action).to eq("export_offers")
    expect(log.resource).to eq(organization)
    expect(log.user).to eq(admin)
    expect(log.visibility).to eq("admin-only")
    expect(log.extra["export_format"]).to eq("csv")
    expect(log.extra["records_count"]).to eq(1)
    expect(log.extra["list"]).to eq("active")
    expect(log.extra["filters"]).to include("status_eq" => "active")
  end

  it "downloads only archived offers" do
    create(:offer, organization:, institution:, status: "archived", title: { "pl" => "Archiwum specjalne", "en" => "Special archive" })

    get "/pl/admin/volunteering/offers/archived/export", params: { export_format: "csv", q: { title_or_description_cont: "specjalne" }, page: 2, per_page: 1 }

    expect(response).to have_http_status(:ok)
    expect(response.body).to start_with("\uFEFF")
    expect(response.headers["Content-Disposition"]).to include("oferty_archiwum_")
    expect(exported_titles).to eq(["Archiwum specjalne"])
  end

  it "downloads only deleted offers and records the trash list in the action log" do
    expect do
      get "/pl/admin/volunteering/offers/deleted/export", params: { export_format: "csv" }
    end.to change(Decidim::ActionLog, :count).by(1)

    expect(response).to have_http_status(:ok)
    expect(response.headers["Content-Disposition"]).to include("oferty_kosz_")
    expect(exported_titles).to eq(["Oferta kosz"])
    expect(Decidim::ActionLog.last.extra["list"]).to eq("deleted")
  end

  context "when the user is an organizer" do
    let(:organizer) do
      create(:user, :confirmed, :admin_terms_accepted, organization:, roles: ["vplat_organizer"]).tap do |user|
        Decidim::Volunteering::Accounts::UserAdditionalData.create!(
          user:,
          organization:,
          institution:,
          first_name: "Jan",
          last_name: "Kowalski"
        )
      end
    end

    before { login_as organizer, scope: :user }

    it "does not download the file" do
      expect { export }.not_to change(Decidim::ActionLog, :count)

      expect(response).to have_http_status(:redirect)
      expect(response.location).to include("/admin")
      expect(response.media_type).not_to eq("text/csv")
    end

    it "does not export the archive" do
      expect do
        get "/pl/admin/volunteering/offers/archived/export", params: { export_format: "csv" }
      end.not_to change(Decidim::ActionLog, :count)

      expect(response).to have_http_status(:redirect)
      expect(response.media_type).not_to eq("text/csv")
    end
  end

  def translated_title(offer)
    offer.title["pl"]
  end
end
