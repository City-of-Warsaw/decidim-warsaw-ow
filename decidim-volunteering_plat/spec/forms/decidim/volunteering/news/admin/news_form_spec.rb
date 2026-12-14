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
          let(:highlight_position) { nil }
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
                "highlight_position" => highlight_position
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

          context "with highlight position" do
            let(:highlight_position) { 1 }

            it { is_expected.to be_valid }

            context "when the position is outside the allowed range" do
              let(:highlight_position) { 4 }

              it { is_expected.not_to be_valid }
            end

            context "when the position is already taken" do
              let!(:holder) { create(:news, :highlighted, organization:, title: { en: "Occupied title", pl: "Occupied title" }) }

              it { is_expected.not_to be_valid }

              it "marks the occupied option as disabled" do
                expect(subject.taken_highlight_positions).to eq([1])
              end

              it "marks the occupied option without the holder title" do
                label = subject.highlight_position_options.find { |option| option.last == 1 }.first

                expect(label).not_to include("Occupied title")
                expect(label).to eq(highlight_position_label("occupied_unpublished"))
              end
            end

            context "when the taken position belongs to a published news item" do
              let!(:holder) { create(:news, :highlighted, :published, organization:, title: { en: "Occupied title", pl: "Occupied title" }) }

              it "marks the option as taken without the unpublished marker" do
                label = subject.highlight_position_options.find { |option| option.last == 1 }.first

                expect(label).not_to include("Occupied title")
                expect(label).to eq(highlight_position_label("occupied"))
              end
            end

            context "when editing the record that already holds the position" do
              let!(:holder) { create(:news, :highlighted, organization:, slug: "existing-news") }
              let(:slug) { holder.slug }

              subject do
                described_class.from_params(attributes).with_context(
                  current_organization: organization,
                  current_user: user,
                  news_id: holder.id
                )
              end

              it { is_expected.to be_valid }

              it "does not disable its own position" do
                expect(subject.taken_highlight_positions).to be_empty
              end
            end

            def highlight_position_label(key)
              scope = "decidim.volunteering.news.admin.news.form"
              I18n.t(
                "highlight_position.#{key}",
                scope:,
                label: I18n.t("highlight_position.position_1", scope:)
              )
            end
          end
        end
      end
    end
  end
end
