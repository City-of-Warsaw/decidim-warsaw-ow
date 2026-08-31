# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::DocumentGenerator::Admin
  describe DocumentGenerationRecipientsPreviewService do
    let(:organization) { create(:organization, available_locales: [:en]) }
    let(:institution) { create(:institution, :confirmed, organization: organization) }
    let(:offer) { create(:offer, organization: organization, institution: institution, status: :active, positions_enabled: true) }
    let(:volunteer) { create(:user, :confirmed, organization: organization) }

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

    it "returns status required payload when status is blank" do
      result = described_class.call(offer: offer, application_status: nil)

      expect(result[:state]).to eq("status_required")
      expect(result[:count]).to eq(0)
      expect(result[:title]).to be_present
      expect(result[:description]).to be_present
      expect(result[:details]).to be_nil
    end

    it "returns ready payload with recipients count and scope details" do
      result = described_class.call(offer: offer, application_status: "accepted")

      expect(result[:state]).to eq("ready")
      expect(result[:count]).to eq(1)
      expect(result[:title]).to include("1")
      expect(result[:details][:sections].size).to eq(1)
      expect(result[:details][:sections].first[:items]).to be_present
      expect(result[:details][:footer]).to be_present
    end

    it "returns empty payload when no recipients match the selected status" do
      result = described_class.call(offer: offer, application_status: "rejected")

      expect(result[:state]).to eq("empty")
      expect(result[:count]).to eq(0)
      expect(result[:title]).to eq(I18n.t("title_none", scope: described_class::I18N_SCOPE))
      expect(result[:details][:sections].first[:items]).to be_present
      expect(result[:details][:footer]).to eq(I18n.t("empty_note", scope: described_class::I18N_SCOPE))
    end

    it "includes selected positions and task teams in additional conditions" do
      result = described_class.call(
        offer: offer,
        application_status: "accepted",
        position_ids: [position.id],
        task_team_ids: [task_team.id]
      )

      condition_section = result[:details][:sections].find do |section|
        section[:items].any? { |item| item.include?("Coordinator") || item.include?("Team Alpha") }
      end

      expect(condition_section).to be_present
      expect(condition_section[:items].join(" ")).to include("Coordinator")
      expect(condition_section[:items].join(" ")).to include("Team Alpha")
    end

    it "does not include position and task team conditions for rejected status" do
      result = described_class.call(
        offer: offer,
        application_status: "rejected",
        position_ids: [position.id],
        task_team_ids: [task_team.id]
      )

      expect(result[:details][:sections].size).to eq(1)
    end
  end
end
