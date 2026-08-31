# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Accounts
  describe DocumentsAggregatorService do
    let(:organization) { create(:organization, available_locales: [:en]) }
    let(:institution) { create(:institution, :confirmed, organization: organization) }
    let(:offer) { create(:offer, organization: organization, institution: institution, status: :active) }
    let(:admin) { create(:user, :confirmed, organization: organization) }
    let(:volunteer) { create(:user, :confirmed, organization: organization) }
    let!(:application) do
      Decidim::Volunteering::Offers::OfferApplication.create!(
        offer: offer,
        user: volunteer,
        application_type: "individual",
        application_status: "accepted",
        first_name: "Jan",
        last_name: "Kowalski"
      )
    end
    let!(:shared_file) do
      Decidim::Volunteering::Offers::OfferFile.create!(
        name: "Shared file",
        offer: offer,
        user: admin,
        organization: organization,
        share: {
          "share" => "all",
          "position_ids" => [],
          "task_team_ids" => [],
          "offer_tag_ids" => []
        }
      )
    end
    let!(:private_file) do
      Decidim::Volunteering::Offers::OfferFile.create!(
        name: "Private file",
        offer: offer,
        user: admin,
        organization: organization,
        share: {
          "share" => "none",
          "position_ids" => [],
          "task_team_ids" => [],
          "offer_tag_ids" => []
        }
      )
    end

    it "includes only accessible offer files" do
      documents = described_class.new(application, volunteer).call
      offer_file_documents = documents.select { |document| document.type == :offer_file }

      expect(offer_file_documents.map(&:document)).to contain_exactly(shared_file)
    end
  end
end
