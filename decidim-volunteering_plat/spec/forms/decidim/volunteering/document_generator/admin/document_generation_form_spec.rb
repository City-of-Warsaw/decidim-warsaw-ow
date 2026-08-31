# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::DocumentGenerator::Admin
  describe DocumentGenerationForm do
    subject { described_class.from_params(attributes) }

    let(:attributes) do
      {
        template_id: 1,
        selection_mode: selection_mode,
        application_status: application_status,
        position_ids: position_ids,
        task_team_ids: task_team_ids,
        volunteer_ids: volunteer_ids
      }
    end
    let(:selection_mode) { "criteria" }
    let(:application_status) { "accepted" }
    let(:position_ids) { [] }
    let(:task_team_ids) { [] }
    let(:volunteer_ids) { [] }

    describe "validations" do
      context "when criteria mode with accepted status" do
        it { is_expected.to be_valid }
      end

      context "when criteria mode with rejected status" do
        let(:application_status) { "rejected" }

        it { is_expected.to be_valid }
      end

      context "when selection mode is missing" do
        let(:selection_mode) { nil }
        let(:application_status) { nil }

        it "is invalid" do
          expect(subject).not_to be_valid
          expect(subject.errors[:selection_mode]).to be_present
          expect(subject.errors[:base]).to be_present
        end
      end

      context "when criteria mode without status" do
        let(:application_status) { nil }

        it "is invalid" do
          expect(subject).not_to be_valid
          expect(subject.errors[:application_status]).to be_present
        end
      end

      context "when people mode without volunteers" do
        let(:selection_mode) { "people" }
        let(:application_status) { nil }

        it "is invalid" do
          expect(subject).not_to be_valid
          expect(subject.errors[:base]).to be_present
        end
      end

      context "when people mode with volunteers" do
        let(:selection_mode) { "people" }
        let(:application_status) { nil }
        let(:volunteer_ids) { [12] }

        it { is_expected.to be_valid }
      end

      context "when expiry date is in the past" do
        let(:attributes) do
          {
            template_id: 1,
            selection_mode: "criteria",
            application_status: "accepted",
            expiry_date: Date.yesterday
          }
        end

        it "is invalid" do
          expect(subject).not_to be_valid
          expect(subject.errors[:expiry_date]).to be_present
        end
      end
    end
  end
end
