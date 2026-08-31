# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers::Admin
  describe OfferEventRecipientsQuery do
    let(:organization) { create(:organization, available_locales: [:en]) }
    let(:institution) { create(:institution, :confirmed, organization: organization) }
    let(:offer) { create(:offer, organization: organization, institution: institution, status: :active, positions_enabled: true) }
    let(:accepted_user) { create(:user, :confirmed, organization: organization) }
    let(:in_recruitment_user) { create(:user, :confirmed, organization: organization) }
    let(:other_accepted_user) { create(:user, :confirmed, organization: organization) }
    let(:organizer) { create(:user, :confirmed, organization: organization) }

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
    let!(:in_recruitment_application) do
      Decidim::Volunteering::Offers::OfferApplication.create!(
        offer: offer,
        user: in_recruitment_user,
        application_type: "individual",
        application_status: "in_recruitment",
        first_name: "Iga",
        last_name: "Recruitment"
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

    def query_result(allowed_application_statuses: [], position_ids: [], task_team_ids: [], offer_tag_ids: [])
      described_class.for_criteria(
        offer: offer,
        allowed_application_statuses: allowed_application_statuses,
        position_ids: position_ids,
        task_team_ids: task_team_ids,
        offer_tag_ids: offer_tag_ids
      )
    end

    it "returns accepted and in_recruitment users when no criteria are given" do
      expect(query_result).to contain_exactly(accepted_user, in_recruitment_user, other_accepted_user)
    end

    it "filters by application statuses" do
      expect(query_result(allowed_application_statuses: ["in_recruitment"])).to contain_exactly(in_recruitment_user)
    end

    context "when filtering by task teams" do
      before do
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
      end

      it "returns users with matching task teams" do
        expect(query_result(task_team_ids: [task_team.id])).to contain_exactly(accepted_user)
      end
    end

    context "when filtering by positions and task teams" do
      before do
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
      end

      it "applies AND between position and task team criteria" do
        expect(
          query_result(position_ids: [position.id], task_team_ids: [task_team.id])
        ).to contain_exactly(accepted_user)
      end
    end

    context "when querying from a persisted offer event" do
      let!(:offer_event) do
        Decidim::Volunteering::Offers::OfferEvent.create!(
          offer: offer,
          title: { en: "Training", pl: "Szkolenie" },
          description: { en: "Desc", pl: "Opis" },
          start_date: Date.current + 2.days,
          end_date: Date.current + 2.days,
          sign_up_start_date: Date.current.beginning_of_day,
          sign_up_end_date: (Date.current + 1.day).end_of_day,
          has_blocks: false,
          status: "upcoming",
          allowed_application_statuses: []
        )
      end

      before do
        offer_event.offer_tags << offer_tag
        Decidim::Volunteering::Offers::OfferApplicationTag.create!(
          offer_application: accepted_application,
          offer_tag: offer_tag
        )
      end

      it "resolves recipients from event associations" do
        expect(described_class.for(offer_event)).to contain_exactly(accepted_user)
      end
    end
  end
end
