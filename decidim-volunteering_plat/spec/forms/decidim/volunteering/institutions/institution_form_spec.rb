# frozen_string_literal: true

require "spec_helper"

module Decidim
  module Volunteering
    module Institutions
      describe InstitutionForm do
        subject { described_class.from_params(attributes).with_context(current_organization: organization, institution:) }

        let(:institution) { nil }
        let(:organization) { create(:organization) }
        let(:name) { Faker::Localized.company }
        let(:description) do
          { en: Faker::Localized.sentence }
        end
        let(:short_name) { "Skrócona Nazwa instytucji" }
        let(:email) { "instytucja@example.org" }
        let(:phone_number) { "500123456" }
        let(:website) { "https://example.org" }
        let(:street_name) { "Testowa" }
        let(:building_no) { "1" }
        let(:apartment_no) { "" }
        let(:postal_code) { "00-000" }
        let(:city) { "Warszawa" }
        let(:logo) { upload_test_file(Decidim::Dev.test_file("city.jpeg", "image/jpeg")) }
        let(:nip) { ::Faker::Number.number(digits: 11).to_s }
        let(:krs) { ::Faker::Number.number(digits: 11).to_s }
        let(:regon) { ::Faker::Number.number(digits: 9).to_s }
        let(:is_branch) { false }
        let(:legal_form) { "" }
        let(:video) { "" }
        let(:contact_email) { Faker::Internet.unique.email }
        let(:contact_phone) { "500123456" }
        let(:faq_about_us) { { en: ::Faker::Lorem.paragraph } }
        let(:faq_mission_values) { { en: ::Faker::Lorem.paragraph } }
        let(:faq_volunteers_role) { { en: ::Faker::Lorem.paragraph } }
        let(:faq_what_makes_us_unique) { { en: ::Faker::Lorem.paragraph } }
        let(:faq_volunteers_support) { { en: ::Faker::Lorem.paragraph } }
        let(:contact_additional_info) { { en: ::Faker::Lorem.paragraph } }
        let(:social_media) { [] }

        let(:attributes) do
          {
            "name" => name,
            "description" => description,
            "short_name" => short_name,
            "email" => email,
            "phone_number" => phone_number,
            "website" => website,
            "street_name" => street_name,
            "building_no" => building_no,
            "apartment_no" => apartment_no,
            "postal_code" => postal_code,
            "city" => city,
            "logo" => logo,
            "nip" => nip,
            "krs" => krs,
            "regon" => regon,
            "is_branch" => is_branch,
            "legal_form" => legal_form,
            "video" => video,
            "contact_email" => contact_email,
            "contact_phone" => contact_phone,
            "social_media" => social_media
          }
        end

        context "when everything is OK" do
          it { is_expected.to be_valid }
        end

        context "when name is not present" do
          let(:name) { "" }

          it { is_expected.not_to be_valid }
        end

        context "when description is not present" do
          let(:description) { { en: "" } }

          it { is_expected.not_to be_valid }
        end

        context "when city is not present" do
          let(:city) { "" }

          it { is_expected.not_to be_valid }
        end

        context "when street name is not present" do
          let(:street_name) { "" }

          it { is_expected.not_to be_valid }
        end

        context "when building number is not present" do
          let(:building_no) { "" }

          it { is_expected.not_to be_valid }
        end

        context "when postal code is not present" do
          let(:postal_code) { "" }

          it { is_expected.not_to be_valid }
        end

        describe "email" do
          context "when email is not present" do
            let(:email) { "" }

            it { is_expected.not_to be_valid }
          end

          context "when email is not valid" do
            let(:email) { "invalidmail" }

            it { is_expected.not_to be_valid }
          end
        end

        describe "REGON" do
          context "when is not present" do
            let(:regon) { "" }

            it { is_expected.not_to be_valid }
          end

          context "when is 14 characters length" do
            let(:regon) { "12345678901234" }

            it { is_expected.to be_valid }
          end

          context "when is not 9 or 14 characters length" do
            let(:regon) { "1234567890123" }

            it { is_expected.not_to be_valid }
          end
        end

        describe "NIP" do
          context "when is not present" do
            let(:nip) { "" }

            it { is_expected.to be_valid }
          end

          context "when is not 10 or 11 characters length" do
            let(:nip) { "123456789" }

            it { is_expected.not_to be_valid }
          end

          context "when is 10 characters length" do
            let(:nip) { "1234567890" }

            it { is_expected.to be_valid }
          end
        end

        context "when url is present and is not valid" do
          let(:website) { "invalidurl" }

          it { is_expected.not_to be_valid }
        end

        describe "contact email" do
          context "when is not present" do
            let(:contact_email) { "" }

            it { is_expected.not_to be_valid }
          end

          context "when is present and is not valid" do
            let(:contact_email) { "invalidmail" }

            it { is_expected.not_to be_valid }
          end
        end

        describe "contact phone" do
          context "when is not present" do
            let(:contact_phone) { "" }

            it { is_expected.to be_valid }
          end

          context "when is present and is not valid" do
            let(:contact_phone) { "500" }

            it { is_expected.not_to be_valid }
          end
        end

        context "when creating" do
          context "when logo is not present" do
            let(:logo) { nil }

            it { is_expected.to be_valid }
          end
        end

        context "when updating" do
          let(:institution) { create(:institution) }

          context "when logo is not present" do
            let(:logo) { nil }

            it { is_expected.not_to be_valid }
          end
        end
      end
    end
  end
end
