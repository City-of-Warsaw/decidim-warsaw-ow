# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Accounts
  describe AvailableUserSurveysQuery do
    let(:organization) { create(:organization, available_locales: [:en]) }
    let(:institution) { create(:institution, :confirmed, organization: organization) }
    let(:offer) { create(:offer, organization: organization, institution: institution, status: :active) }
    let(:volunteer) { create(:user, :confirmed, organization: organization) }
    let(:organizer) { create(:user, :confirmed, organization: organization) }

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

    def create_published_survey(tags: [])
      survey = Decidim::Volunteering::Offers::OfferSurvey.create!(
        offer: offer,
        user: organizer,
        organization: organization,
        metadata: { "survey_type" => "personal" }
      )
      Decidim::Forms::Questionnaire.create!(
        title: { en: "Survey #{survey.id}" },
        published_at: Time.current,
        questionnaire_for: survey
      )
      survey.offer_tags = tags if tags.any?
      survey
    end

    it "returns surveys without tags for any accepted volunteer" do
      survey = create_published_survey

      expect(described_class.for(application)).to contain_exactly(survey)
    end

    it "returns tagged surveys only when application has a matching tag" do
      matching_survey = create_published_survey(tags: [offer_tag])
      create_published_survey(tags: [other_offer_tag])

      Decidim::Volunteering::Offers::OfferApplicationTag.create!(
        offer_application: application,
        offer_tag: offer_tag
      )

      expect(described_class.for(application)).to contain_exactly(matching_survey)
    end

    it "excludes tagged surveys when application has no matching tags" do
      create_published_survey(tags: [offer_tag])

      expect(described_class.for(application)).to be_empty
    end

    it "returns position-targeted surveys when application has a matching position" do
      position = Decidim::Volunteering::Position.create!(
        offer: offer,
        title: { en: "Coordinator" }
      )
      survey = create_published_survey
      survey.positions << position

      Decidim::Volunteering::Offers::OfferApplicationPosition.create!(
        application: application,
        position: position
      )

      expect(described_class.for(application)).to contain_exactly(survey)
    end

    it "excludes position-targeted surveys when application has no matching position" do
      position = Decidim::Volunteering::Position.create!(
        offer: offer,
        title: { en: "Coordinator" }
      )
      survey = create_published_survey
      survey.positions << position

      expect(described_class.for(application)).to be_empty
    end
  end
end
