# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers
  describe Admin::WithdrawVerificationOffer do
    subject { described_class.new(offer, current_user) }

    let(:organization) { create(:organization, available_locales: [:en, :pl]) }
    let(:institution) { create(:institution, :confirmed, organization: organization) }

    describe "#call" do
      context "when offer is in verifying status" do
        let!(:offer) do
          create(:offer, 
            organization: organization, 
            institution: institution,
            status: :verifying,
            title: { en: "Verifying Offer", pl: "Oferta w weryfikacji" }
          )
        end

        context "when user is an organizer" do
          let(:current_user) { create(:user, :confirmed, organization: organization) }

          before do
            allow(current_user).to receive(:organizer?).and_return(true)
            allow(current_user).to receive(:institution).and_return(institution)
          end

          it "changes status to draft" do
            subject.call
            expect(offer.reload.status).to eq("draft")
          end

          it "broadcasts :ok" do
            expect { subject.call }.to broadcast(:ok)
          end
        end

        context "when user is an admin" do
          let(:current_user) { create(:user, :admin, :confirmed, organization: organization) }

          before do
            allow(current_user).to receive(:organizer?).and_return(false)
          end

          it "changes status to changes_required" do
            subject.call
            expect(offer.reload.status).to eq("changes_required")
          end

          it "broadcasts :ok" do
            expect { subject.call }.to broadcast(:ok)
          end
        end
      end

      context "when offer is in published_verifying status" do
        let!(:offer) do
          create(:offer, 
            organization: organization, 
            institution: institution,
            status: :published_verifying,
            title: { en: "Published Verifying Offer", pl: "Opublikowana oferta w weryfikacji" }
          )
        end

        context "when user is an organizer" do
          let(:current_user) { create(:user, :confirmed, organization: organization) }

          before do
            allow(current_user).to receive(:organizer?).and_return(true)
            allow(current_user).to receive(:institution).and_return(institution)
          end

          it "changes status to published_changes_required (not draft)" do
            subject.call
            expect(offer.reload.status).to eq("published_changes_required")
          end

          it "broadcasts :ok" do
            expect { subject.call }.to broadcast(:ok)
          end
        end

        context "when user is an admin" do
          let(:current_user) { create(:user, :admin, :confirmed, organization: organization) }

          before do
            allow(current_user).to receive(:organizer?).and_return(false)
          end

          it "changes status to published_changes_required" do
            subject.call
            expect(offer.reload.status).to eq("published_changes_required")
          end
        end
      end

      context "when offer has invalid status" do
        let!(:offer) do
          create(:offer, 
            organization: organization, 
            institution: institution,
            status: :active,
            title: { en: "Active Offer", pl: "Aktywna oferta" }
          )
        end

        let(:current_user) { create(:user, :confirmed, organization: organization) }

        it "broadcasts :invalid with :invalid_status" do
          expect { subject.call }.to broadcast(:invalid, :invalid_status)
        end

        it "does not change the status" do
          subject.call rescue nil
          expect(offer.reload.status).to eq("active")
        end
      end
    end
  end
end
