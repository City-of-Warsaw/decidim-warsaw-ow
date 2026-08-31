# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers::Admin
  describe MessageForm do
    subject { described_class.from_params(attributes) }

    let(:attributes) do
      {
        title: title,
        content: content,
        selection_mode: selection_mode,
        application_statuses: application_statuses,
        position_ids: position_ids,
        task_team_ids: task_team_ids,
        offer_tag_ids: offer_tag_ids,
        volunteer_ids: volunteer_ids,
        recipient_ids: recipient_ids
      }
    end
    let(:title) { "Message title" }
    let(:content) { "Message content" }
    let(:selection_mode) { "criteria" }
    let(:application_statuses) { [] }
    let(:position_ids) { [] }
    let(:task_team_ids) { [] }
    let(:offer_tag_ids) { [] }
    let(:volunteer_ids) { [] }
    let(:recipient_ids) { [] }

    describe "validations" do
      context "when criteria mode without filters" do
        it "is invalid" do
          expect(subject).not_to be_valid
          expect(subject.errors[:recipient_ids]).to be_present
        end
      end

      context "when criteria mode with filters" do
        let(:application_statuses) { ["accepted"] }
        let(:position_ids) { [1] }

        it { is_expected.to be_valid }
      end

      context "when criteria mode with only a position filter" do
        let(:position_ids) { [1] }

        it { is_expected.to be_valid }
      end

      context "when selection mode is missing" do
        let(:selection_mode) { nil }

        it "is invalid" do
          expect(subject).not_to be_valid
          expect(subject.errors[:selection_mode]).to be_present
          expect(subject.errors[:recipient_ids]).to be_present
        end
      end

      context "when people mode without volunteers" do
        let(:selection_mode) { "people" }

        it "is invalid" do
          expect(subject).not_to be_valid
          expect(subject.errors[:volunteer_ids]).to be_present
        end
      end

      context "when people mode with volunteers" do
        let(:selection_mode) { "people" }
        let(:volunteer_ids) { [12] }

        it { is_expected.to be_valid }
      end

      context "when all mode is selected" do
        let(:selection_mode) { "all" }

        it { is_expected.to be_valid }
        it { is_expected.to be_all_mode_selected }
      end

      context "when preselected recipients are present" do
        let(:organization) { create(:organization) }
        let(:user) { create(:user, :confirmed, organization: organization) }
        let(:selection_mode) { nil }
        let(:recipient_ids) { [user.id.to_s] }

        it { is_expected.to be_valid }
      end
    end
  end
end
