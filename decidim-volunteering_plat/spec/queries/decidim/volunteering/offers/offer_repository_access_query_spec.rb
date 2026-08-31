# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers
  describe OfferRepositoryAccessQuery do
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
    let!(:offer_tag) do
      Decidim::Volunteering::Offers::OfferTag.create!(
        offer: offer,
        name: "Senior"
      )
    end

    describe ".accessible_for?" do
      it "denies access when share is none" do
        expect(described_class.accessible_for?(application: application, share_config: { "share" => "none" })).to be(false)
      end

      it "grants access to accepted volunteers when share is all" do
        expect(described_class.accessible_for?(application: application, share_config: { "share" => "all" })).to be(true)
      end

      it "denies access to non-accepted volunteers when share is all" do
        application.update!(application_status: "awaiting")

        expect(described_class.accessible_for?(application: application, share_config: { "share" => "all" })).to be(false)
      end

      it "grants access for narrow position sharing when volunteer has only the selected position" do
        Decidim::Volunteering::Offers::OfferApplicationPosition.create!(
          application: application,
          position: position
        )

        share_config = {
          "share" => "narrow",
          "position_ids" => [position.id.to_s],
          "task_team_ids" => [],
          "offer_tag_ids" => []
        }

        expect(described_class.accessible_for?(application: application, share_config: share_config)).to be(true)
      end

      it "denies access for narrow position sharing when volunteer also belongs to a task team" do
        Decidim::Volunteering::Offers::OfferApplicationPosition.create!(
          application: application,
          position: position
        )
        Decidim::Volunteering::Offers::OfferTaskTeamMember.create!(
          application: application,
          offer_task_team: task_team,
          user: volunteer
        )

        share_config = {
          "share" => "narrow",
          "position_ids" => [position.id.to_s],
          "task_team_ids" => [],
          "offer_tag_ids" => []
        }

        expect(described_class.accessible_for?(application: application, share_config: share_config)).to be(false)
      end

      it "grants access for narrow tag sharing when volunteer has a matching tag" do
        Decidim::Volunteering::Offers::OfferApplicationTag.create!(
          offer_application: application,
          offer_tag: offer_tag
        )

        share_config = {
          "share" => "narrow",
          "position_ids" => [],
          "task_team_ids" => [],
          "offer_tag_ids" => [offer_tag.id.to_s]
        }

        expect(described_class.accessible_for?(application: application, share_config: share_config)).to be(true)
      end
    end

    describe ".recipients_for" do
      it "returns accepted volunteers for all sharing" do
        recipients = described_class.recipients_for(offer: offer, share_config: { "share" => "all" })

        expect(recipients).to contain_exactly(volunteer)
      end

      it "returns no recipients for none sharing" do
        recipients = described_class.recipients_for(offer: offer, share_config: { "share" => "none" })

        expect(recipients).to be_empty
      end
    end
  end
end
