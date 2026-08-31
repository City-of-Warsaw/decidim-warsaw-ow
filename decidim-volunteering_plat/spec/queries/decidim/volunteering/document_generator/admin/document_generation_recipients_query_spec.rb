# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::DocumentGenerator::Admin
  describe DocumentGenerationRecipientsQuery do
    let(:organization) { create(:organization, available_locales: [:en]) }
    let(:institution) { create(:institution, :confirmed, organization: organization) }
    let(:offer) { create(:offer, organization: organization, institution: institution, status: :active, positions_enabled: true) }

    let(:accepted_user) { create(:user, :confirmed, organization: organization) }
    let(:rejected_user) { create(:user, :confirmed, organization: organization) }
    let(:other_accepted_user) { create(:user, :confirmed, organization: organization) }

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
    let!(:rejected_application) do
      Decidim::Volunteering::Offers::OfferApplication.create!(
        offer: offer,
        user: rejected_user,
        application_type: "individual",
        application_status: "rejected",
        first_name: "Robert",
        last_name: "Rejected"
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

    def query_result(application_status:, position_ids: [], task_team_ids: [])
      described_class.call(
        offer: offer,
        application_status: application_status,
        position_ids: position_ids,
        task_team_ids: task_team_ids
      )
    end

    it "returns all accepted applications without filters" do
      expect(query_result(application_status: "accepted")).to contain_exactly(
        accepted_application,
        other_accepted_application
      )
    end

    it "returns all rejected applications and ignores position filters" do
      Decidim::Volunteering::Offers::OfferApplicationPosition.create!(
        application: rejected_application,
        position: position
      )

      expect(
        query_result(application_status: "rejected", position_ids: [position.id])
      ).to contain_exactly(rejected_application)
    end

    it "filters accepted applications by position (OR within section)" do
      Decidim::Volunteering::Offers::OfferApplicationPosition.create!(
        application: accepted_application,
        position: position
      )
      Decidim::Volunteering::Offers::OfferApplicationPosition.create!(
        application: other_accepted_application,
        position: other_position
      )

      expect(
        query_result(application_status: "accepted", position_ids: [position.id])
      ).to contain_exactly(accepted_application)
    end

    it "filters accepted applications by task team" do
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

      expect(
        query_result(application_status: "accepted", task_team_ids: [task_team.id])
      ).to contain_exactly(accepted_application)
    end

    it "applies AND between position and task team sections" do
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
        query_result(
          application_status: "accepted",
          position_ids: [position.id],
          task_team_ids: [task_team.id]
        )
      ).to contain_exactly(accepted_application)
    end
  end
end
