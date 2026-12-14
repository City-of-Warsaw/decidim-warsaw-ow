# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"

# Covers the project override of Decidim::Admin::Permissions (app/permissions/decidim/admin/permissions.rb).
RSpec.describe Decidim::Admin::Permissions do
  subject { described_class.new(user, permission_action, context).permissions.allowed? }

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:context) { { current_organization: organization } }
  let(:permission_action) { Decidim::PermissionAction.new(scope: :admin, action: :accept, subject: :admin_terms) }

  describe "accepting admin terms" do
    context "when the user is an admin without accepted terms" do
      let(:user) { create(:user, :admin, :confirmed, organization:) }

      it { is_expected.to be true }
    end

    %w(vplat_organizer vplat_partner user_manager).each do |role|
      context "when the user has the #{role} role without accepted terms" do
        let(:user) { create(:user, :confirmed, organization:, roles: [role]) }

        it { is_expected.to be true }
      end
    end

    context "when the user is a volunteer" do
      let(:user) { create(:user, :confirmed, organization:, roles: ["vplat_volunteer"]) }

      it "is not allowed" do
        allowed = begin
          subject
        rescue Decidim::PermissionAction::PermissionNotSetError
          false
        end
        expect(allowed).to be false
      end
    end
  end
end
