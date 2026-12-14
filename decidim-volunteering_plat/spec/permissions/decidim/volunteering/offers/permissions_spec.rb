# frozen_string_literal: true

require "spec_helper"

describe Decidim::Volunteering::Offers::Permissions do
  subject { described_class.new(user, permission_action, context).permissions.allowed? }

  let(:user) { create(:user, :admin, organization:) }
  let(:organizer) { create(:organizer, organization:) }
  let(:organization) { create(:organization) }
  let(:context) { {} }
  let(:permission_action) { Decidim::PermissionAction.new(**action) }

  describe "for the admin menu" do
    it "allows users with permissions to see the menu entry" do
      [user, organizer].each do |current_user|
        expect(described_class.admin_menu_entry_allowed?(current_user, :enter, :volunteering_offers)).to be_truthy
      end
    end

    it "denies users without permissions to see the menu entry" do
      [create(:user, organization:)].each do |current_user|
        expect(described_class.admin_menu_entry_allowed?(current_user, :enter, :volunteering_offers)).to be_falsy
      end
    end
  end

  # Checks if the described_class should allow the current action or not.
  #
  # Parameter +access+ is a hash with keys `:org_admin` i `:organizer`.
  shared_examples "access for roles" do |access|
    context "when user is org admin" do
      it_behaves_like "access for role", access[:org_admin]
    end

    context "when user is an organizer" do
      let(:user) { organizer }

      it_behaves_like "access for role", access[:organizer]
    end
  end

  # Checks if the described_class should allow the current action or not.
  #
  # Parameter +access+ is a boolean where true means that should allow
  # and false means that should not allow.
  shared_examples "access for role" do |access|
    case access
    when true
      it { is_expected.to be true }
    when :not_set
      it_behaves_like "permission is not set"
    else
      it { is_expected.to be false }
    end
  end

  context "when the scope is not public neither admin," do
    let(:action) do
      { scope: :foo, action: :read, subject: :dummy_resource }
    end

    it_behaves_like "permission is not set"
  end

  context "when the action is for the public part" do
    context "when any other action" do
      let(:action) do
        { scope: :public, action: :foo, subject: :bar }
      end

      it_behaves_like "permission is not set"
    end
  end

  context "when the action is for the admin part" do
    context "when no user is given" do
      let(:user) { nil }
      let(:action) do
        { scope: :admin, action: :read, subject: :dummy_resource }
      end

      it_behaves_like "permission is not set"
    end

    context "when reading the admin dashboard" do
      let(:action) do
        { scope: :admin, action: :read, subject: :admin_dashboard }
      end

      it_behaves_like(
        "access for roles",
        org_admin: true,
        organizer: false
      )
    end

    context "when reading a participatory_space" do
      let(:action) do
        { scope: :admin, action: :read, subject: :participatory_space }
      end

      it_behaves_like(
        "access for roles",
        org_admin: true,
        organizer: false
      )
    end

    describe "in the volunteering offers module" do
      context "when entering volunteering offers" do
        let(:action) do
          { scope: :admin, action: :enter, subject: :volunteering_offers }
        end

        it_behaves_like(
          "access for roles",
          org_admin: true,
          organizer: true
        )
      end

      context "when managing volunteering offers" do
        let(:action) do
          { scope: :admin, action: :manage, subject: :volunteering_offers }
        end

        it_behaves_like(
          "access for roles",
          org_admin: true,
          organizer: true
        )
      end

      context "when exporting volunteering offers" do
        let(:action) do
          { scope: :admin, action: :export, subject: :volunteering_offers }
        end

        it_behaves_like(
          "access for roles",
          org_admin: true,
          organizer: false
        )
      end

      context "when managing volunteering offers registration form" do
        let(:action) do
          { scope: :admin, action: :update, subject: :questionnaire }
        end

        it_behaves_like(
          "access for roles",
          org_admin: true,
          organizer: true
        )
      end
    end
  end
end
