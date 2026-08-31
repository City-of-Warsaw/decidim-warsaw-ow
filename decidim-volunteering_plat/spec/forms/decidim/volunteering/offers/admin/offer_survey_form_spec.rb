# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers::Admin
  describe OfferSurveyForm do
    subject do
      form = described_class.from_params(attributes).with_context(context)
      form.questionnaire = OfferSurveyQuestionnaire.new
      form
    end

    let(:organization) { create(:organization, available_locales: [:en]) }
    let(:institution) { create(:institution, :confirmed, organization: organization) }
    let(:offer) { create(:offer, organization: organization, institution: institution, status: :active, positions_enabled: true) }
    let(:user) { create(:user, :confirmed, organization: organization) }
    let(:context) { { current_organization: organization, current_user: user, offer: offer } }

    before do
      allow_any_instance_of(Decidim::Volunteering::Offer).to receive(:geocode)
    end

    let!(:position) do
      Decidim::Volunteering::Position.create!(
        offer: offer,
        title: { en: "Coordinator" }
      )
    end
    let!(:offer_tag) do
      Decidim::Volunteering::Offers::OfferTag.create!(
        offer: offer,
        name: "English"
      )
    end

    let(:attributes) do
      {
        title_en: "Survey title",
        survey_type: "personal",
        published: false,
        target_group: target_group,
        positions: positions,
        task_teams: task_teams,
        offer_tag_ids: offer_tag_ids
      }
    end
    let(:target_group) { "all" }
    let(:positions) { [] }
    let(:task_teams) { [] }
    let(:offer_tag_ids) { [] }

    describe "validations" do
      it { is_expected.to be_valid }

      context "when narrow without criteria" do
        let(:target_group) { "narrow" }

        it "is invalid" do
          expect(subject).not_to be_valid
          expect(subject.errors[:target_group]).to be_present
        end
      end

      context "when narrow with tags only" do
        let(:target_group) { "narrow" }
        let(:offer_tag_ids) { [offer_tag.id] }

        it { is_expected.to be_valid }
      end
    end

    describe "#map_model" do
      let!(:survey) do
        Decidim::Volunteering::Offers::OfferSurvey.create!(
          offer: offer,
          user: user,
          organization: organization,
          metadata: { "survey_type" => "anonymous" }
        )
      end

      before do
        Decidim::Forms::Questionnaire.create!(
          title: { en: "Existing survey" },
          questionnaire_for: survey
        )
        survey.offer_tags << offer_tag
        survey.positions << position
      end

      it "maps tags and sets narrow target group" do
        form = described_class.from_model(survey).with_context(context)

        expect(form.offer_tag_ids).to contain_exactly(offer_tag.id)
        expect(form.positions).to contain_exactly(position.id)
        expect(form.target_group).to eq("narrow")
      end
    end

    describe "#target_group_available?" do
      it "is true when offer has tags" do
        offer_without_positions = create(:offer, organization: organization, institution: institution, status: :active)
        Decidim::Volunteering::Offers::OfferTag.create!(offer: offer_without_positions, name: "OnlyTag")
        form = described_class.from_params({}).with_context(context.merge(offer: offer_without_positions))

        expect(form.target_group_available?).to be(true)
      end
    end
  end
end
