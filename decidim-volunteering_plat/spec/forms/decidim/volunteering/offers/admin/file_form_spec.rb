# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers::Admin
  describe FileForm do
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
        name: "Shared document",
        share: share,
        position_ids: position_ids,
        task_team_ids: task_team_ids,
        offer_tag_ids: offer_tag_ids,
        hidden_offer_file: "present"
      }
    end
    let(:share) { "narrow" }
    let(:position_ids) { [position.id] }
    let(:task_team_ids) { [] }
    let(:offer_tag_ids) { [] }

    describe "narrow sharing validation" do
      context "when no criteria are selected" do
        let(:position_ids) { [] }

        it "is invalid" do
          expect(subject).not_to be_valid
          expect(subject.errors[:share]).to be_present
        end
      end

      context "when at least one position is selected" do
        it "passes narrow share validation" do
          subject.validate
          expect(subject.errors[:share]).to be_empty
        end
      end
    end

    describe "catalog inheritance" do
      let(:attributes) do
        {
          name: "Catalog file",
          decidim_volunteering_catalog_id: 1,
          hidden_offer_file: "present"
        }
      end

      it "does not require share when file belongs to a catalog" do
        expect(subject).to be_valid
      end
    end

    describe "#share_data_attributes" do
      it "clears narrow criteria when share is all" do
        form = described_class.from_params(
          name: "Document",
          share: "all",
          position_ids: [position.id],
          hidden_offer_file: "present"
        ).with_context(offer: offer)

        expect(form.share_data_attributes).to eq(
          share: "all",
          position_ids: [],
          task_team_ids: [],
          offer_tag_ids: []
        )
      end
    end
  end
end
