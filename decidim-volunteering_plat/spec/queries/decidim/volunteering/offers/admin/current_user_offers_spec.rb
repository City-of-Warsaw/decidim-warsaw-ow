# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers::Admin
  describe CurrentUserOffers do
    subject { described_class.for(organization, current_user) }

    let(:organization) { create(:organization, available_locales: [:en, :pl]) }
    let(:institution) { create(:institution, :confirmed, organization: organization) }
    let(:other_institution) { create(:institution, :confirmed, organization: organization) }

    let!(:draft_offer) do
      create(:offer, 
        organization: organization, 
        institution: institution,
        status: :draft,
        title: { en: "Draft Offer", pl: "Oferta Robocza" }
      )
    end

    let!(:verifying_offer) do
      create(:offer, 
        organization: organization, 
        institution: institution,
        status: :verifying,
        title: { en: "Verifying Offer", pl: "Oferta w weryfikacji" }
      )
    end

    let!(:active_offer) do
      create(:offer, 
        organization: organization, 
        institution: institution,
        status: :active,
        title: { en: "Active Offer", pl: "Aktywna oferta" }
      )
    end

    let!(:deleted_offer) do
      create(:offer, 
        organization: organization, 
        institution: institution,
        status: :deleted,
        title: { en: "Deleted Offer", pl: "Usunięta oferta" }
      )
    end

    let!(:other_institution_draft) do
      create(:offer, 
        organization: organization, 
        institution: other_institution,
        status: :draft,
        title: { en: "Other Draft", pl: "Inna Robocza" }
      )
    end

    describe "#query" do
      context "when user is an organizer" do
        let(:current_user) { create(:user, :confirmed, organization: organization) }

        before do
          allow(current_user).to receive(:organizer?).and_return(true)
          allow(current_user).to receive(:institution).and_return(institution)
        end

        it "returns offers from the organizer's institution only" do
          expect(subject).to include(draft_offer)
          expect(subject).to include(verifying_offer)
          expect(subject).to include(active_offer)
          expect(subject).not_to include(other_institution_draft)
        end

        it "includes draft offers" do
          expect(subject).to include(draft_offer)
        end

        it "excludes deleted offers" do
          expect(subject).not_to include(deleted_offer)
        end
      end

      context "when user is an admin" do
        let(:current_user) { create(:user, :admin, :confirmed, organization: organization) }

        before do
          allow(current_user).to receive(:organizer?).and_return(false)
        end

        it "returns offers from all institutions" do
          expect(subject).to include(verifying_offer)
          expect(subject).to include(active_offer)
        end

        it "excludes draft offers" do
          expect(subject).not_to include(draft_offer)
          expect(subject).not_to include(other_institution_draft)
        end

        it "excludes deleted offers" do
          expect(subject).not_to include(deleted_offer)
        end
      end
    end
  end
end
