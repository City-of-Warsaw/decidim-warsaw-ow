# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers
  describe OfferFileDownloadService do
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
    let(:file) do
      Decidim::Volunteering::Offers::OfferFile.create!(
        name: "Procedures",
        offer: offer,
        user: admin,
        organization: organization,
        share: share_config
      )
    end
    let(:share_config) do
      {
        "share" => "all",
        "position_ids" => [],
        "task_team_ids" => [],
        "offer_tag_ids" => []
      }
    end
    let(:service) { described_class.new(application, file) }

    describe "#can_download?" do
      it "returns true when file is shared with all accepted volunteers" do
        expect(service.can_download?).to be(true)
      end

      it "returns false when file is not shared" do
        file.update!(share: share_config.merge("share" => "none"))

        expect(service.can_download?).to be(false)
      end

      it "uses inherited share from catalog" do
        catalog = Decidim::Volunteering::Offers::OfferCatalog.create!(
          name: "Onboarding",
          offer: offer,
          user: admin,
          share: {
            "share" => "none",
            "position_ids" => [],
            "task_team_ids" => [],
            "offer_tag_ids" => []
          }
        )
        file.update!(catalog: catalog, share: { "share" => "all" })

        expect(service.can_download?).to be(false)
      end
    end
  end
end
