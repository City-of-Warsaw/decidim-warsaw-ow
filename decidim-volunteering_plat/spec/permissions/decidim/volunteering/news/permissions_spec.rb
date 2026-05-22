# frozen_string_literal: true

require "spec_helper"

describe Decidim::Volunteering::News::Permissions do
  subject { described_class.new(user, permission_action, context).permissions.allowed? }

  let(:user) { create(:user, organization:) }
  let(:organization) { create(:organization) }
  let(:news) { create(:news, organization:) }
  let(:context) { {} }
  let(:scope) { :public }
  let(:permission_action) { Decidim::PermissionAction.new(**action) }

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

  shared_examples "access for roles" do |access|
    context "when user is admin" do
      let(:user) { create(:user, :admin, organization:) }
      it_behaves_like "access for role", access[:admin]
    end

    context "when user is not an admin" do
      it_behaves_like "access for role", access[:user]
    end
  end

  context "when enter a news" do
    let(:action) do
      { action: :enter, subject: :news, scope: }
    end
    let(:context) do
      { news: }
    end

    context "when news is not published" do
      let(:news) { create(:news, :unpublished, organization:) }

      context "when user is admin" do
        let(:user) { create(:user, :admin, organization:) }

        it { is_expected.to be true }
      end

      context "when user is not admin" do
        let(:user) { create(:user, organization:) }

        it { is_expected.to be false }
      end
    end

    context "when news is published without visibility dates" do
      context "when visibility dates are not set" do
        let(:news) { create(:news, :published, organization:) }

        it_behaves_like "access for roles", admin: true, user: true
      end

      context "when visibility start date is in the future" do
        let(:news) { create(:news, :published, organization:, visibility_start_date: 1.week.from_now) }

        it_behaves_like "access for roles", admin: true, user: false
      end

      context "when visibility end date is in the past" do
        let(:news) { create(:news, :published, organization:, visibility_end_date: 1.week.ago) }

        it_behaves_like "access for roles", admin: true, user: false
      end
    end
  end
end
