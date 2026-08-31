# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Accounts
  describe AvailableEventsQuery do
    let(:organization) { create(:organization, available_locales: [:en]) }
    let(:institution) { create(:institution, :confirmed, organization: organization) }
    let(:offer) { create(:offer, organization: organization, institution: institution, status: :active) }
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

    it "returns events without task team restrictions for all eligible volunteers" do
      expect(described_class.new(application).query).to contain_exactly(offer_event)
    end

    context "when event is narrowed by task team" do
      before do
        offer_event.task_teams << task_team
      end

      it "excludes volunteers who are not members of the selected task team" do
        expect(described_class.new(application).query).to be_empty
      end

      it "includes volunteers who belong to the selected task team" do
        Decidim::Volunteering::Offers::OfferTaskTeamMember.create!(
          application: application,
          offer_task_team: task_team,
          user: volunteer
        )

        expect(described_class.new(application).query).to contain_exactly(offer_event)
      end

      it "excludes volunteers who belong only to a different task team" do
        Decidim::Volunteering::Offers::OfferTaskTeamMember.create!(
          application: application,
          offer_task_team: other_task_team,
          user: volunteer
        )

        expect(described_class.new(application).query).to be_empty
      end
    end
  end
end
