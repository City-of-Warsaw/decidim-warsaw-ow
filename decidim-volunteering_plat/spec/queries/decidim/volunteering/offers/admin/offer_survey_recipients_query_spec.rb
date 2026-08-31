# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers::Admin
  describe OfferSurveyRecipientsQuery do
    let(:organization) { create(:organization, available_locales: [:en]) }
    let(:institution) { create(:institution, :confirmed, organization: organization) }
    let(:offer) { create(:offer, organization: organization, institution: institution, status: :active, positions_enabled: true) }
    let(:accepted_user) { create(:user, :confirmed, organization: organization) }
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

    def query_result(position_ids: [], task_team_ids: [], offer_tag_ids: [])
      described_class.for_criteria(
        offer: offer,
        position_ids: position_ids,
        task_team_ids: task_team_ids,
        offer_tag_ids: offer_tag_ids
      )
    end

    it "returns all accepted users when no criteria are given" do
      expect(query_result).to contain_exactly(accepted_user, other_accepted_user)
    end

    context "when filtering by tags" do
      before do
        Decidim::Volunteering::Offers::OfferApplicationTag.create!(
          offer_application: accepted_application,
          offer_tag: offer_tag
        )
        Decidim::Volunteering::Offers::OfferApplicationTag.create!(
          offer_application: other_accepted_application,
          offer_tag: other_offer_tag
        )
      end

      it "returns users with matching tags" do
        expect(query_result(offer_tag_ids: [offer_tag.id])).to contain_exactly(accepted_user)
      end
    end

    context "when filtering by position and tags" do
      before do
        Decidim::Volunteering::Offers::OfferApplicationPosition.create!(
          application: accepted_application,
          position: position
        )
        Decidim::Volunteering::Offers::OfferApplicationTag.create!(
          offer_application: accepted_application,
          offer_tag: offer_tag
        )
        Decidim::Volunteering::Offers::OfferApplicationPosition.create!(
          application: other_accepted_application,
          position: position
        )
      end

      it "applies AND between position and tag criteria" do
        expect(query_result(position_ids: [position.id], offer_tag_ids: [offer_tag.id])).to contain_exactly(accepted_user)
      end
    end

    context "when filtering by positions only" do
      before do
        Decidim::Volunteering::Offers::OfferApplicationPosition.create!(
          application: accepted_application,
          position: position
        )
      end

      it "returns users with matching positions regardless of other empty dimensions" do
        expect(query_result(position_ids: [position.id])).to contain_exactly(accepted_user)
      end
    end

    context "when querying from a persisted survey" do
      let!(:survey) do
        Decidim::Volunteering::Offers::OfferSurvey.create!(
          offer: offer,
          user: organizer,
          organization: organization,
          metadata: { "survey_type" => "personal" }
        )
      end

      before do
        survey.offer_tags << offer_tag
        Decidim::Volunteering::Offers::OfferApplicationTag.create!(
          offer_application: accepted_application,
          offer_tag: offer_tag
        )
      end

      it "resolves recipients from survey associations" do
        expect(described_class.for(survey)).to contain_exactly(accepted_user)
      end
    end
  end
end
