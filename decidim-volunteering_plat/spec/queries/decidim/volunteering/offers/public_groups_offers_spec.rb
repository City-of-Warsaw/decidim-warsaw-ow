# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers
  describe PublicGroupsOffers do
    subject(:query) { described_class.new(organization, filters).query }

    let(:organization) { create(:organization, available_locales: [:en, :pl]) }
    let(:filters) { {} }

    let!(:on_site) do
      create(
        :offer,
        organization:,
        status: :active,
        visibility_start_date: 1.day.ago.to_date,
        visibility_end_date: 1.day.from_now.to_date,
        recipients: ["family_groups"],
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
        recipients: ["employees_groups"],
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
        recipients: ["scholar_groups"],
        location_type: "away"
      )
    end

    describe "#query (format_type filter)" do
      context "when selecting on_site" do
        let(:filters) { { format_type: ["on_site"] } }

        it "returns only on-site group offers" do
          expect(query).to contain_exactly(on_site)
        end
      end

      context "when selecting multiple options" do
        let(:filters) { { format_type: ["online", "away"] } }

        it "returns union of selected buckets" do
          expect(query).to include(online, away)
          expect(query).not_to include(on_site)
        end
      end

      context "when using legacy in_person value" do
        let(:filters) { { format_type: ["in_person"] } }

        it "treats it as everything except online" do
          expect(query).to include(on_site, away)
          expect(query).not_to include(online)
        end
      end
    end
  end
end

