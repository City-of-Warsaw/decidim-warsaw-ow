# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"

RSpec.describe Decidim::Volunteering::Accounts::Permissions do
  # NeedsPermission treats an unset permission as denied.
  subject do
    described_class.new(user, permission_action, context).permissions.allowed?
  rescue Decidim::PermissionAction::PermissionNotSetError
    false
  end

  let(:organization) { create(:organization, available_locales: [:en]) }
  let(:institution) { create(:institution, :confirmed, organization:) }
  let(:offer) { create(:offer, organization:, institution:, status: :active) }
  let(:user) { create(:user, :confirmed, organization:, roles: ["vplat_volunteer"]) }
  let(:application_status) { "accepted" }
  let(:application) do
    Decidim::Volunteering::Offers::OfferApplication.create!(
      offer:,
      user:,
      application_type: "individual",
      application_status:,
      first_name: "Jan",
      last_name: "Kowalski"
    )
  end
  let(:context) { { application: } }
  let(:permission_action) { Decidim::PermissionAction.new(**action) }
  let(:action) { { scope: :public, action: :enter, subject: :documents } }

  %w(accepted resignation rejected).each do |status|
    context "when the application status is #{status}" do
      let(:application_status) { status }

      it { is_expected.to be true }
    end
  end

  context "when the application status is awaiting" do
    let(:application_status) { "awaiting" }

    it { is_expected.to be false }
  end

  context "when the user does not own the application" do
    let(:owner) { create(:user, :confirmed, organization:, roles: ["vplat_volunteer"]) }
    let(:application) do
      Decidim::Volunteering::Offers::OfferApplication.create!(
        offer:,
        user: owner,
        application_type: "individual",
        application_status:,
        first_name: "Jan",
        last_name: "Kowalski"
      )
    end

    it { is_expected.to be false }
  end
end
