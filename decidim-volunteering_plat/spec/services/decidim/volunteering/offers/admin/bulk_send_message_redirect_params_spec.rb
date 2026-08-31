# frozen_string_literal: true

require "spec_helper"

module Decidim
  module Volunteering
    module Offers
      module Admin
        describe BulkSendMessageRedirectParams do
          describe ".filters_applied?" do
            it "returns false for blank filters" do
              expect(described_class.filters_applied?({})).to be(false)
              expect(described_class.filters_applied?(nil)).to be(false)
              expect(described_class.filters_applied?(application_status: "", offer_position: "", offer_tags: ["", nil])).to be(false)
              expect(described_class.filters_applied?(offer_position: [], offer_tags: [])).to be(false)
            end

            it "returns true when any filter has a value" do
              expect(described_class.filters_applied?(application_status: "accepted")).to be(true)
              expect(described_class.filters_applied?(offer_position: "12")).to be(true)
              expect(described_class.filters_applied?(offer_tags: ["3"])).to be(true)
            end
          end

          describe ".for_recruitment" do
            it "maps list filters to criteria params and omits empty dimensions" do
              params = described_class.for_recruitment(
                filters: {
                  application_status: "accepted",
                  offer_position: "5",
                  offer_tags: ["1", "", "2"]
                }
              )

              expect(params[:selection_mode]).to eq("criteria")
              expect(params[:application_statuses]).to eq(["accepted"])
              expect(params[:position_ids]).to eq(["5"])
              expect(params[:tag_ids]).to eq(["1", "2"])
            end

            it "omits empty dimensions" do
              params = described_class.for_recruitment(filters: { application_status: "awaiting" })

              expect(params).to eq(
                selection_mode: "criteria",
                application_statuses: ["awaiting"]
              )
            end
          end

          describe ".for_accepted_volunteers" do
            it "always includes accepted status and maps position and tag filters" do
              params = described_class.for_accepted_volunteers(
                filters: { offer_position: ["8", "9"], offer_tags: ["4"] }
              )

              expect(params[:selection_mode]).to eq("criteria")
              expect(params[:application_statuses]).to eq(["accepted"])
              expect(params[:position_ids]).to eq(["8", "9"])
              expect(params[:tag_ids]).to eq(["4"])
            end

            it "includes accepted status even when only one dimension is filtered" do
              params = described_class.for_accepted_volunteers(filters: { offer_tags: ["4"] })

              expect(params).to eq(
                selection_mode: "criteria",
                application_statuses: ["accepted"],
                tag_ids: ["4"]
              )
            end
          end
        end
      end
    end
  end
end
