# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers
  describe OffersFilteringCounters do
    subject(:counters) { described_class.new(query_object).query }

    let(:organization) { create(:organization, available_locales: [:en, :pl]) }
    let(:filters) { {} }
    let(:query_object) { PublicIndividualsOffers.new(organization, filters) }

    let!(:once_on_site) do
      create(
        :offer,
        organization:,
        status: :active,
        visibility_start_date: 1.day.ago.to_date,
        visibility_end_date: 1.day.from_now.to_date,
        recipients: ["individuals"],
        offer_types: ["once"],
        location_type: "exact_address"
      )
    end

    let!(:once_online) do
      create(
        :offer,
        organization:,
        status: :active,
        visibility_start_date: 1.day.ago.to_date,
        visibility_end_date: 1.day.from_now.to_date,
        recipients: ["individuals"],
        offer_types: ["once"],
        location_type: "online"
      )
    end

    let!(:permanent_away) do
      create(
        :offer,
        organization:,
        status: :active,
        visibility_start_date: 1.day.ago.to_date,
        visibility_end_date: 1.day.from_now.to_date,
        recipients: ["individuals"],
        offer_types: ["permanent"],
        location_type: "away"
      )
    end

    describe "#query" do
      it "returns format_type counters with 3 keys" do
        expect(counters[:format_type].attributes).to include("on_site", "online", "away")
      end
    end

    describe "#format_type counters" do
      it "counts each participation form bucket" do
        format_type = counters[:format_type]

        expect(format_type.on_site).to eq(1)
        expect(format_type.online).to eq(1)
        expect(format_type.away).to eq(1)
      end

      context "when other filters are active (offer_type)" do
        let(:filters) { { offer_type: ["once"] } }

        it "respects other filters while counting buckets" do
          format_type = counters[:format_type]

          expect(format_type.on_site).to eq(1)
          expect(format_type.online).to eq(1)
          expect(format_type.away).to eq(0)
        end

        it "does not apply the format_type filter itself when counting" do
          query_object_with_format_selected = PublicIndividualsOffers.new(organization, filters.merge(format_type: ["online"]))
          format_type = described_class.new(query_object_with_format_selected).query[:format_type]

          # still counts on_site within the (offer_type) filtered result set
          expect(format_type.on_site).to eq(1)
          expect(format_type.online).to eq(1)
          expect(format_type.away).to eq(0)
        end
      end
    end
  end
end

