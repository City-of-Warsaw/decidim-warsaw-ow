# frozen_string_literal: true

require "spec_helper"

module Decidim
  module Volunteering
    module News
      module Admin
        describe NewsForm do
          subject { described_class.from_params(attributes).with_context(current_organization: organization, current_user: user) }

          let(:organization) { create(:organization) }
          let(:user) { create(:user) }
          let(:title) do
            { en: "News title" }
          end
          let(:slug) { "news-slug" }
          let(:body) do
            { en: "News content" }
          end
          let(:lead) do
            { en: "News lead" }
          end
          let(:visibility_start_date) { nil }
          let(:visibility_end_date) { nil }
          let(:featured_image) { upload_test_file(Decidim::Dev.test_file("city.jpeg", "image/jpeg")) }
          let(:attributes) do
            {
              "news" => {
                "title_en" => title[:en],
                "body_en" => body[:en],
                "slug" => slug,
                "lead_en" => lead[:en],
                "visibility_start_date" => visibility_start_date,
                "visibility_end_date" => visibility_end_date,
                "featured_image" => featured_image,
              }
            }
          end

          context "when everything is ok" do
            it { is_expected.to be_valid }
          end

          context "when default language in title is missing" do
            let(:title) do
              { pl: "Aktualność testowa" }
            end

            it { is_expected.not_to be_valid }
          end

          context "when default language body is missing" do
            let(:body) do
              { pl: "Treść aktualności" }
            end

            it { is_expected.not_to be_valid }
          end

          context "with visibility dates" do
            context "when visibility start date is later than visibility end date" do
              let(:visibility_start_date) { 1.second.from_now }
              let(:visibility_end_date) { Time.zone.now }

              it { is_expected.not_to be_valid }
            end

            context "when visibility start date is equal to visibility end date" do
              let(:visibility_start_date) { 1.hour.from_now }
              let(:visibility_end_date) { visibility_start_date }

              it { is_expected.not_to be_valid }
            end
          end

          context "when slug is taken" do
            let!(:news) { create(:news, slug:) }

            it { is_expected.not_to be_valid }
          end
        end
      end
    end
  end
end
