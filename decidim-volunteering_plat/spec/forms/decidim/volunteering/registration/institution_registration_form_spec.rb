# frozen_string_literal: true

require "spec_helper"

module Decidim
  module Volunteering
    module Registration
      describe InstitutionRegistrationForm do
        subject { described_class.from_params(attributes).with_context(current_organization: organization, current_user: user) }

        let(:organization) { create(:organization) }
        let(:user) { create(:user) }
        let(:account_type) { "vplat_organizer" }
        let(:name) { "jkowalski" }
        let(:first_name) { "Jan" }
        let(:last_name) { "Kowalski" }
        let(:email) { Faker::Internet.email }
        let(:organizer_phone_number) { "500123456" }
        let(:tos_agreement) { true }
        let(:password) { Faker::Internet.password(min_length: 15) }
        let(:password_confirm) { password }
        let(:rodo) { false }
        let(:presidential_agreement) { true }

        let(:institution_attributes) { build(:institution_form_attributes) }

        let(:attributes) do
          {
            "name" => name,
            "account_type" => account_type,
            "first_name" => first_name,
            "last_name" => last_name,
            "email" => email,
            "organizer_phone_number" => organizer_phone_number,
            "tos_agreement" => tos_agreement,
            "password" => password,
            "password_confirm" => password_confirm,
            "rodo" => rodo,
            "presidential_agreement" => presidential_agreement,
            "institution" => institution_attributes.attributes
          }
        end

        context "when everything is ok" do
          it { is_expected.to be_valid }
        end

        context "when first name is not present" do
          let(:first_name) { "" }

          it { is_expected.not_to be_valid }
        end

        context "when last name is not present" do
          let(:last_name) { "" }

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

        context "when institution form is invalid" do
          let(:institution_attributes) { build(:institution_form_attributes, name: nil) }

          it "is expected not to be valid" do
            expect(subject).not_to be_valid
          end

          it "adds nested errors to :institution" do
            subject.valid?
            expect(subject.errors[:institution]).not_to be_empty
          end
        end
      end
    end
  end
end
