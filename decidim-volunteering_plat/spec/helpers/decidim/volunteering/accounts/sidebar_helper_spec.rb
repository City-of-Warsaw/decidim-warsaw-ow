# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"

# type: :model keeps RSpec from mixing this helper into the example group.
RSpec.describe Decidim::Volunteering::Accounts::SidebarHelper, type: :model do
  subject(:sidebar) do
    offer_application = application
    viewer = current_user

    Class.new do
      include Decidim::Volunteering::Accounts::SidebarHelper

      define_method(:application) { offer_application }
      define_method(:current_user) { viewer }
    end.new
  end

  let(:organization) { create(:organization, available_locales: [:en]) }
  let(:institution) { create(:institution, :confirmed, organization:) }
  let(:offer) { create(:offer, organization:, institution:, status: :active) }
  let(:current_user) { create(:user, :confirmed, organization:, roles: ["vplat_volunteer"]) }
  let(:application) do
    Decidim::Volunteering::Offers::OfferApplication.create!(
      offer:,
      user: current_user,
      application_type: "individual",
      application_status: "rejected",
      first_name: "Jan",
      last_name: "Kowalski"
    )
  end

  describe "#documents_visible?" do
    it "is true for a rejected volunteer when a final work card exists" do
      Decidim::Volunteering::WorkCard.create!(
        offer:,
        application:,
        status: "final",
        withdrawn: false
      )

      expect(sidebar.documents_visible?).to be true
    end

    it "is false for a rejected volunteer without documents" do
      expect(sidebar.documents_visible?).to be false
    end
  end
end
