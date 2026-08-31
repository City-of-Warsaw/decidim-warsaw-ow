# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers::Admin
  describe CatalogForm do
    subject { described_class.from_params(attributes).with_context(offer: offer) }

    let(:organization) { create(:organization, available_locales: [:en]) }
    let(:institution) { create(:institution, :confirmed, organization: organization) }
    let(:offer) { create(:offer, organization: organization, institution: institution, status: :active, positions_enabled: true) }
    let!(:position) do
      Decidim::Volunteering::Position.create!(
        offer: offer,
        title: { en: "Coordinator", pl: "Koordynator" }
      )
    end
    let(:attributes) do
      {
        name: "Training materials",
        share: share,
        position_ids: position_ids,
        task_team_ids: [],
        offer_tag_ids: []
      }
    end
    let(:share) { "narrow" }
    let(:position_ids) { [position.id] }

    describe "narrow sharing validation" do
      context "when no criteria are selected" do
        let(:position_ids) { [] }

        it "is invalid" do
          expect(subject).not_to be_valid
          expect(subject.errors[:share]).to be_present
        end
      end

      context "when at least one position is selected" do
        it "is valid" do
          expect(subject).to be_valid
        end
      end
    end
  end
end
