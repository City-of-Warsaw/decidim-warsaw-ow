# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers::Admin
  describe MessageRecipientsPreviewService do
    let(:organization) { create(:organization, available_locales: [:en]) }
    let(:institution) { create(:institution, :confirmed, organization: organization) }
    let(:offer) { create(:offer, organization: organization, institution: institution, status: :active, positions_enabled: true) }
    let(:volunteer) { create(:user, :confirmed, organization: organization) }

    before do
      allow_any_instance_of(Decidim::Volunteering::Offer).to receive(:geocode)
    end

    let!(:application) do
      Decidim::Volunteering::Offers::OfferApplication.create!(
        offer: offer,
        user: volunteer,
        application_type: "individual",
        application_status: "accepted",
        first_name: "Jan",
        last_name: "Kowalski"
      )
    end

    let!(:position) do
      Decidim::Volunteering::Position.create!(
        offer: offer,
        title: { en: "Coordinator", pl: "Koordynator" }
      )
    end
    let!(:task_team) do
      Decidim::Volunteering::Offers::OfferTaskTeam.create!(
        offer: offer,
        name: "Team Alpha"
      )
    end
    let!(:offer_tag) do
      Decidim::Volunteering::Offers::OfferTag.create!(
        offer: offer,
        name: "English"
      )
    end

    it "returns criteria required payload when no filters are selected" do
      result = described_class.call(offer: offer)

      expect(result[:state]).to eq("criteria_required")
      expect(result[:count]).to eq(0)
      expect(result[:title]).to eq(I18n.t("select_criteria_title", scope: described_class::I18N_SCOPE))
      expect(result[:description]).to eq(I18n.t("select_criteria", scope: described_class::I18N_SCOPE))
      expect(result[:details]).to be_nil
    end

    it "shows recipients summary when only a position filter is selected" do
      result = described_class.call(offer: offer, position_ids: [position.id])

      expect(result[:state]).not_to eq("criteria_required")
      expect(result[:description]).to be_nil
      expect(result[:details]).to be_present
    end

    it "includes selected statuses in a single scope item joined by commas" do
      awaiting_user = create(:user, :confirmed, organization: organization)
      Decidim::Volunteering::Offers::OfferApplication.create!(
        offer: offer,
        user: awaiting_user,
        application_type: "individual",
        application_status: "awaiting",
        first_name: "Anna",
        last_name: "Awaiting"
      )

      result = described_class.call(offer: offer, application_statuses: ["accepted", "awaiting"])

      expect(result[:count]).to eq(2)
      expect(result[:details][:sections].first[:items]).to contain_exactly(
        I18n.t(
          "scope_status_item",
          scope: described_class::I18N_SCOPE,
          status: "Accepted, Awaiting"
        )
      )
    end

    it "returns empty title when no recipients match the selected range" do
      result = described_class.call(offer: offer, application_statuses: ["resignation"])

      expect(result[:state]).to eq("empty")
      expect(result[:count]).to eq(0)
      expect(result[:title]).to eq(I18n.t("title_none", scope: described_class::I18N_SCOPE))
      expect(result[:details][:sections].first[:items]).to be_present
      expect(result[:details][:footer]).to eq(I18n.t("empty_note", scope: described_class::I18N_SCOPE))
    end

    it "uses send-to-all statuses and ignores extra filters" do
      rejected_user = create(:user, :confirmed, organization: organization)
      Decidim::Volunteering::Offers::OfferApplication.create!(
        offer: offer,
        user: rejected_user,
        application_type: "individual",
        application_status: "rejected",
        first_name: "Ola",
        last_name: "Rejected"
      )

      result = described_class.call(
        offer: offer,
        selection_mode: "all",
        application_statuses: ["rejected"],
        position_ids: [position.id]
      )

      expect(result[:state]).to eq("ready")
      expect(result[:count]).to eq(1)
      expect(result[:details][:sections].first[:items]).to contain_exactly(
        I18n.t(
          "scope_status_item",
          scope: described_class::I18N_SCOPE,
          status: "Awaiting, In recruitment, Accepted"
        )
      )
      expect(result[:details][:sections].size).to eq(1)
    end

    it "includes selected positions, task teams and tags in additional conditions" do
      result = described_class.call(
        offer: offer,
        application_statuses: ["accepted"],
        position_ids: [position.id],
        task_team_ids: [task_team.id],
        offer_tag_ids: [offer_tag.id]
      )

      condition_section = result[:details][:sections].find do |section|
        section[:heading] == I18n.t("additional_conditions_heading", scope: described_class::I18N_SCOPE)
      end

      expect(condition_section).to be_present
      expect(condition_section[:items].join(" ")).to include("Coordinator")
      expect(condition_section[:items].join(" ")).to include("Team Alpha")
      expect(condition_section[:items].join(" ")).to include("English")
    end
  end
end
