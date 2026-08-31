# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers::Admin
  describe MessageRecipientsQuery do
    let(:organization) { create(:organization, available_locales: [:en]) }
    let(:institution) { create(:institution, :confirmed, organization: organization) }
    let(:offer) { create(:offer, organization: organization, institution: institution, status: :active, positions_enabled: true) }

    let(:accepted_user) { create(:user, :confirmed, organization: organization) }
    let(:awaiting_user) { create(:user, :confirmed, organization: organization) }
    let(:other_accepted_user) { create(:user, :confirmed, organization: organization) }

    before do
      allow_any_instance_of(Decidim::Volunteering::Offer).to receive(:geocode)
    end

    let!(:accepted_application) do
      Decidim::Volunteering::Offers::OfferApplication.create!(
        offer: offer,
        user: accepted_user,
        application_type: "individual",
        application_status: "accepted",
        first_name: "Anna",
        last_name: "Accepted"
      )
    end
    let!(:awaiting_application) do
      Decidim::Volunteering::Offers::OfferApplication.create!(
        offer: offer,
        user: awaiting_user,
        application_type: "individual",
        application_status: "awaiting",
        first_name: "Bartek",
        last_name: "Awaiting"
      )
    end
    let!(:other_accepted_application) do
      Decidim::Volunteering::Offers::OfferApplication.create!(
        offer: offer,
        user: other_accepted_user,
        application_type: "individual",
        application_status: "accepted",
        first_name: "Ola",
        last_name: "Other"
      )
    end

    let!(:position) do
      Decidim::Volunteering::Position.create!(
        offer: offer,
        title: { en: "Coordinator", pl: "Koordynator" }
      )
    end
    let!(:other_position) do
      Decidim::Volunteering::Position.create!(
        offer: offer,
        title: { en: "Support", pl: "Wsparcie" }
      )
    end
    let!(:task_team) do
      Decidim::Volunteering::Offers::OfferTaskTeam.create!(
        offer: offer,
        name: "Team Alpha"
      )
    end
    let!(:other_task_team) do
      Decidim::Volunteering::Offers::OfferTaskTeam.create!(
        offer: offer,
        name: "Team Beta"
      )
    end
    let!(:offer_tag) do
      Decidim::Volunteering::Offers::OfferTag.create!(
        offer: offer,
        name: "English"
      )
    end
    let!(:other_offer_tag) do
      Decidim::Volunteering::Offers::OfferTag.create!(
        offer: offer,
        name: "Weekend"
      )
    end

    def query_result(application_statuses: [], position_ids: [], task_team_ids: [], offer_tag_ids: [])
      described_class.call(
        offer: offer,
        application_statuses: application_statuses,
        position_ids: position_ids,
        task_team_ids: task_team_ids,
        offer_tag_ids: offer_tag_ids
      )
    end

    it "returns all applications when no filters are provided" do
      expect(query_result).to contain_exactly(
        accepted_application,
        awaiting_application,
        other_accepted_application
      )
    end

    it "filters by application statuses" do
      expect(query_result(application_statuses: ["awaiting"])).to contain_exactly(awaiting_application)
    end

    it "filters by position with OR within section" do
      Decidim::Volunteering::Offers::OfferApplicationPosition.create!(
        application: accepted_application,
        position: position
      )
      Decidim::Volunteering::Offers::OfferApplicationPosition.create!(
        application: other_accepted_application,
        position: other_position
      )

      expect(query_result(position_ids: [position.id])).to contain_exactly(accepted_application)
    end

    it "filters by task team" do
      Decidim::Volunteering::Offers::OfferTaskTeamMember.create!(
        application: accepted_application,
        offer_task_team: task_team,
        user: accepted_user
      )
      Decidim::Volunteering::Offers::OfferTaskTeamMember.create!(
        application: other_accepted_application,
        offer_task_team: other_task_team,
        user: other_accepted_user
      )

      expect(query_result(task_team_ids: [task_team.id])).to contain_exactly(accepted_application)
    end

    it "filters by tags" do
      Decidim::Volunteering::Offers::OfferApplicationTag.create!(
        offer_application: accepted_application,
        offer_tag: offer_tag
      )
      Decidim::Volunteering::Offers::OfferApplicationTag.create!(
        offer_application: other_accepted_application,
        offer_tag: other_offer_tag
      )

      expect(query_result(offer_tag_ids: [offer_tag.id])).to contain_exactly(accepted_application)
    end

    it "applies AND between dimensions" do
      Decidim::Volunteering::Offers::OfferApplicationPosition.create!(
        application: accepted_application,
        position: position
      )
      Decidim::Volunteering::Offers::OfferTaskTeamMember.create!(
        application: accepted_application,
        offer_task_team: task_team,
        user: accepted_user
      )

      Decidim::Volunteering::Offers::OfferApplicationPosition.create!(
        application: other_accepted_application,
        position: position
      )
      Decidim::Volunteering::Offers::OfferTaskTeamMember.create!(
        application: other_accepted_application,
        offer_task_team: other_task_team,
        user: other_accepted_user
      )

      expect(
        query_result(position_ids: [position.id], task_team_ids: [task_team.id])
      ).to contain_exactly(accepted_application)
    end

    it "returns unique user ids via user_ids_for" do
      user_ids = described_class.user_ids_for(offer: offer, application_statuses: ["accepted"])

      expect(user_ids).to contain_exactly(accepted_user.id, other_accepted_user.id)
    end
  end
end
