# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers
  describe PublicIndividualsOffers do
    subject(:query) { described_class.new(organization, filters).query }

    let(:organization) { create(:organization, available_locales: [:en, :pl]) }
    let(:filters) { {} }

    let!(:on_site_exact) do
      create(
        :offer,
        organization:,
        status: :active,
        visibility_start_date: 1.day.ago.to_date,
        visibility_end_date: 1.day.from_now.to_date,
        recipients: ["individuals"],
        location_type: "exact_address"
      )
    end

    let!(:on_site_districts) do
      create(
        :offer,
        organization:,
        status: :active,
        visibility_start_date: 1.day.ago.to_date,
        visibility_end_date: 1.day.from_now.to_date,
        recipients: ["individuals"],
        location_type: "districts"
      )
    end

    let!(:online) do
      create(
        :offer,
        organization:,
        status: :active,
        visibility_start_date: 1.day.ago.to_date,
        visibility_end_date: 1.day.from_now.to_date,
        recipients: ["individuals"],
        location_type: "online"
      )
    end

    let!(:away) do
      create(
        :offer,
        organization:,
        status: :active,
        visibility_start_date: 1.day.ago.to_date,
        visibility_end_date: 1.day.from_now.to_date,
        recipients: ["individuals"],
        location_type: "away"
      )
    end

    describe "#query (format_type filter)" do
      context "when selecting on_site" do
        let(:filters) { { format_type: ["on_site"] } }

        it "returns offers with exact_address or districts" do
          expect(query).to include(on_site_exact, on_site_districts)
          expect(query).not_to include(online, away)
        end
      end

      context "when selecting online" do
        let(:filters) { { format_type: ["online"] } }

        it "returns only online offers" do
          expect(query).to contain_exactly(online)
        end
      end

      context "when selecting away" do
        let(:filters) { { format_type: ["away"] } }

        it "returns only away offers" do
          expect(query).to contain_exactly(away)
        end
      end

      context "when selecting multiple options" do
        let(:filters) { { format_type: ["on_site", "away"] } }

        it "returns union of selected buckets" do
          expect(query).to include(on_site_exact, on_site_districts, away)
          expect(query).not_to include(online)
        end
      end

      context "when using legacy in_person value" do
        let(:filters) { { format_type: ["in_person"] } }

        it "treats it as everything except online" do
          expect(query).to include(on_site_exact, on_site_districts, away)
          expect(query).not_to include(online)
        end
      end
    end
  end
end

