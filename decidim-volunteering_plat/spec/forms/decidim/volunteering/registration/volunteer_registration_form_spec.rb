# frozen_string_literal: true

require "spec_helper"

module Decidim
  module Volunteering
    module Registration
      describe VolunteerRegistrationForm do
        subject { described_class.from_params(attributes).with_context(current_organization: organization, current_user: user) }

        let(:organization) { create(:organization) }
        let(:user) { create(:user) }
        let(:account_type) { "vplat_volunteer" }
        let(:name) { "jkowalski" }
        let(:first_name) { "Jan" }
        let(:last_name) { "Kowalski" }
        let(:email) { Faker::Internet.email }
        let(:is_adult) { true }
        let(:tos_agreement) { true }
        let(:password) { Faker::Internet.password(min_length: 15) }
        let(:password_confirm) { password }
        let(:rodo) { false }
        let(:presidential_agreement) { true }
        let(:rodo_non_adult) { false }
        let(:rodo_2_non_adult) { false }
        let(:presidential_agreement_non_adult) { false }
        let(:guardian_consent_email) { nil }

        let(:attributes) do
          {
            "name" => name,
            "account_type" => account_type,
            "first_name" => first_name,
            "last_name" => last_name,
            "email" => email,
            "is_adult" => is_adult,
            "tos_agreement" => tos_agreement,
            "password" => password,
            "password_confirm" => password_confirm,
            "rodo" => rodo,
            "presidential_agreement" => presidential_agreement,
            "rodo_non_adult" => rodo_non_adult,
            "rodo_2_non_adult" => rodo_2_non_adult,
            "presidential_agreement_non_adult" => presidential_agreement_non_adult,
            "guardian_consent_email" => guardian_consent_email
          }
        end

        context "when first name is not present" do
          let(:first_name) { "" }

          it { is_expected.not_to be_valid }
        end

        context "when last name is not present" do
          let(:last_name) { "" }

          it { is_expected.not_to be_valid }
        end

        context "when is adult is not present" do
          let(:is_adult) { nil }

          it { is_expected.not_to be_valid }
        end

        context "when confirm password is not present" do
          let(:password_confirm) { "" }

          it { is_expected.not_to be_valid }
        end

        context "when confirm password does not match" do
          let(:password_confirm) { Faker::Internet.password(min_length: 10) }

          it { is_expected.not_to be_valid }
        end

        context "when registering as adult volunteer" do
          context "when everything is OK" do
            it { is_expected.to be_valid }
          end

          context "when presidential agreement is not accepted" do
            let(:presidential_agreement) { false }

            it { is_expected.not_to be_valid }
          end
        end

        context "when registering as minor volunteer" do
          let(:is_adult) { false }
          let(:guardian_consent_email) { Faker::Internet.email }
          let(:rodo_non_adult) { true }
          let(:presidential_agreement_non_adult) { true }

          context "when everything is OK" do
            it { is_expected.to be_valid }
          end

          context "when guardian email is not present" do
            let(:guardian_consent_email) { nil }

            it { is_expected.not_to be_valid }
          end

          context "when guardian email is not valid" do
            let(:guardian_consent_email) { "invalidemail" }

            it { is_expected.not_to be_valid }
          end

          context "when both required consents are not selected" do
            let(:rodo_non_adult) { false }
            let(:presidential_agreement_non_adult) { false }

            it { is_expected.not_to be_valid }
          end
        end
      end
    end
  end
end
