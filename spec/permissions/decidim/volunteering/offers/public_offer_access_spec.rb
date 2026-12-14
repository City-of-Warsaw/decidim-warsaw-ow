# frozen_string_literal: true

require "rails_helper"

# WUM-2855: the public offer page checked only the visibility dates, so deleted and unverified offers were public.
# Only an active offer is public, as on the public offer lists.
RSpec.describe Decidim::Volunteering::Offers::Permissions do
  subject(:allowed) { described_class.new(nil, permission_action, offer:).permissions.allowed? }

  let(:permission_action) { Decidim::PermissionAction.new(scope: :public, action: :enter, subject: :offer) }
  let(:offer) do
    instance_double(Decidim::Volunteering::Offer, status:, status_active?: status == "active", institution: nil,
                                                  visibility_start_date: 1.day.ago, visibility_end_date: 1.day.from_now)
  end

  %w(active).each do |public_status|
    context "when the offer is #{public_status}" do
      let(:status) { public_status }

      it { expect(allowed).to be true }
    end
  end

  # A published offer edited and sent to verification again is hidden too, as on the public lists.
  %w(draft verifying changes_required published_verifying published_changes_required revision expired archived deleted).each do |hidden_status|
    context "when the offer is #{hidden_status}" do
      let(:status) { hidden_status }

      it { expect(allowed).to be false }
    end
  end

  context "when an active offer is outside its visibility dates" do
    let(:status) { "active" }
    let(:offer) do
      instance_double(Decidim::Volunteering::Offer, status:, status_active?: true, institution: nil,
                                                    visibility_start_date: 2.days.ago, visibility_end_date: 1.day.ago)
    end

    it { expect(allowed).to be false }
  end
end
