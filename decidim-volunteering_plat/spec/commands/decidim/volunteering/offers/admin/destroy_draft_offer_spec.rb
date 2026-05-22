# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers
  describe Admin::DestroyDraftOffer do
    subject { described_class.new(offer, current_user) }

    let(:organization) { create(:organization, available_locales: [:en, :pl]) }
    let(:institution) { create(:institution, :confirmed, organization: organization) }
    let(:current_user) { create(:user, :confirmed, organization: organization) }

    let!(:offer) do
      create(:offer, 
        organization: organization, 
        institution: institution,
        status: :draft,
        title: { en: "Draft Offer", pl: "Oferta Robocza" }
      )
    end

    before do
      allow(current_user).to receive(:organizer?).and_return(true)
      allow(current_user).to receive(:institution).and_return(institution)
    end

    describe "#call" do
      context "when the offer is a draft" do
        context "when user is an organizer from the same institution" do
          it "destroys the offer" do
            expect { subject.call }.to change(::Decidim::Volunteering::Offer, :count).by(-1)
          end

          it "broadcasts :ok" do
            expect { subject.call }.to broadcast(:ok)
          end
        end

        context "when user is an admin" do
          before do
            allow(current_user).to receive(:admin?).and_return(true)
            allow(current_user).to receive(:organizer?).and_return(false)
          end

          it "destroys the offer" do
            expect { subject.call }.to change(::Decidim::Volunteering::Offer, :count).by(-1)
          end

          it "broadcasts :ok" do
            expect { subject.call }.to broadcast(:ok)
          end
        end

        context "when user is from a different institution" do
          let(:other_institution) { create(:institution, :confirmed, organization: organization) }

          before do
            allow(current_user).to receive(:institution).and_return(other_institution)
            allow(current_user).to receive(:admin?).and_return(false)
          end

          it "does not destroy the offer" do
            expect { subject.call }.not_to change(::Decidim::Volunteering::Offer, :count)
          end

          it "broadcasts :invalid with :not_authorized" do
            expect { subject.call }.to broadcast(:invalid, :not_authorized)
          end
        end
      end

      context "when the offer is not a draft" do
        let!(:offer) do
          create(:offer, 
            organization: organization, 
            institution: institution,
            status: :verifying,
            title: { en: "Verifying Offer", pl: "Oferta w weryfikacji" }
          )
        end

        it "does not destroy the offer" do
          expect { subject.call }.not_to change(::Decidim::Volunteering::Offer, :count)
        end

        it "broadcasts :invalid with :not_draft" do
          expect { subject.call }.to broadcast(:invalid, :not_draft)
        end
      end

      context "when the offer has associated records" do
        before do
          offer.tasks.create!(title: { en: "Task 1", pl: "Zadanie 1" })
          offer.positions.create!(title: { en: "Position 1", pl: "Stanowisko 1" })
        end

        it "destroys all associated records" do
          expect { subject.call }.to change(Decidim::Volunteering::Task, :count).by(-1)
                                  .and change(Decidim::Volunteering::Position, :count).by(-1)
        end

        it "destroys the offer" do
          expect { subject.call }.to change(::Decidim::Volunteering::Offer, :count).by(-1)
        end
      end
    end
  end
end
