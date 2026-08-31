# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers::Admin
  describe CreateMessage do
    subject { described_class.new(form, current_user, offer) }

    let(:organization) { create(:organization, available_locales: [:en]) }
    let(:institution) { create(:institution, :confirmed, organization: organization) }
    let(:offer) { create(:offer, organization: organization, institution: institution, status: :active) }
    let(:current_user) { create(:user, :confirmed, organization: organization) }
    let(:volunteer) { create(:user, :confirmed, organization: organization) }
    let(:other_volunteer) { create(:user, :confirmed, organization: organization) }
    let(:created_message) do
      instance_double(Decidim::Volunteering::Messaging::Message, persisted?: true)
    end
    let(:sent_kwargs) { {} }

    before do
      allow_any_instance_of(Decidim::Volunteering::Offer).to receive(:geocode)
      allow(Decidim::Volunteering::Messaging::MessageService).to receive(:create_and_send) do |**kwargs|
        sent_kwargs.merge!(kwargs)
        created_message
      end
    end

    let!(:accepted_application) do
      Decidim::Volunteering::Offers::OfferApplication.create!(
        offer: offer,
        user: volunteer,
        application_type: "individual",
        application_status: "accepted",
        first_name: "Anna",
        last_name: "Accepted"
      )
    end
    let!(:awaiting_application) do
      Decidim::Volunteering::Offers::OfferApplication.create!(
        offer: offer,
        user: other_volunteer,
        application_type: "individual",
        application_status: "awaiting",
        first_name: "Bartek",
        last_name: "Awaiting"
      )
    end

    let(:form) do
      MessageForm.from_params(
        title: "Hello",
        content: "Message body",
        selection_mode: selection_mode,
        application_statuses: application_statuses,
        volunteer_ids: volunteer_ids,
        recipient_ids: recipient_ids
      ).with_context(current_organization: organization)
    end
    let(:selection_mode) { "criteria" }
    let(:application_statuses) { [] }
    let(:volunteer_ids) { [] }
    let(:recipient_ids) { [] }

    describe "#call" do
      context "when form is invalid" do
        let(:selection_mode) { nil }

        it "broadcasts invalid" do
          expect { subject.call }.to broadcast(:invalid)
        end
      end

      context "when criteria mode has no filters" do
        it "broadcasts invalid" do
          expect { subject.call }.to broadcast(:invalid)
        end
      end

      context "when criteria mode has no matching recipients" do
        let(:application_statuses) { ["resignation"] }

        it "broadcasts no_recipients" do
          expect { subject.call }.to broadcast(:no_recipients)
        end
      end

      context "when i18n key for no recipients exists" do
        it "provides a translated no_recipients message" do
          message = I18n.t("messages.create.no_recipients", scope: "decidim.volunteering.offers.admin")

          expect(message).to be_present
          expect(message).not_to include("Translation missing")
        end
      end

      context "when criteria mode resolves recipients" do
        let(:application_statuses) { ["accepted"] }

        it "broadcasts ok and sends to matching users" do
          expect { subject.call }.to broadcast(:ok)

          expect(sent_kwargs[:sender]).to eq(current_user)
          expect(sent_kwargs[:title]).to eq("Hello")
          expect(sent_kwargs[:content]).to eq("Message body")
          expect(sent_kwargs[:scope]).to eq("offer")
          expect(sent_kwargs[:scope_id]).to eq(offer.id)
          expect(sent_kwargs[:recipients].map(&:id)).to contain_exactly(volunteer.id)
        end
      end

      context "when people mode is selected" do
        let(:selection_mode) { "people" }
        let(:volunteer_ids) { [other_volunteer.id] }

        it "broadcasts ok and sends to selected users" do
          expect { subject.call }.to broadcast(:ok)
          expect(sent_kwargs[:recipients].map(&:id)).to contain_exactly(other_volunteer.id)
        end
      end

      context "when all mode is selected" do
        let(:selection_mode) { "all" }
        let(:rejected_user) { create(:user, :confirmed, organization: organization) }
        let(:resigned_user) { create(:user, :confirmed, organization: organization) }
        let(:in_recruitment_user) { create(:user, :confirmed, organization: organization) }
        let(:form) do
          MessageForm.from_params(
            title: "Hello",
            content: "Message body",
            selection_mode: selection_mode,
            application_statuses: ["rejected"],
            position_ids: [99],
            volunteer_ids: volunteer_ids,
            recipient_ids: recipient_ids
          ).with_context(current_organization: organization)
        end

        before do
          Decidim::Volunteering::Offers::OfferApplication.create!(
            offer: offer,
            user: in_recruitment_user,
            application_type: "individual",
            application_status: "in_recruitment",
            first_name: "Iga",
            last_name: "Recruitment"
          )
          Decidim::Volunteering::Offers::OfferApplication.create!(
            offer: offer,
            user: rejected_user,
            application_type: "individual",
            application_status: "rejected",
            first_name: "Ola",
            last_name: "Rejected"
          )
          Decidim::Volunteering::Offers::OfferApplication.create!(
            offer: offer,
            user: resigned_user,
            application_type: "individual",
            application_status: "resignation",
            first_name: "Piotr",
            last_name: "Resigned"
          )
        end

        it "sends to awaiting, in recruitment and accepted and ignores extra filters" do
          expect { subject.call }.to broadcast(:ok)
          expect(sent_kwargs[:recipients].map(&:id)).to contain_exactly(
            volunteer.id,
            other_volunteer.id,
            in_recruitment_user.id
          )
        end
      end

      context "when preselected recipients are provided" do
        let(:selection_mode) { nil }
        let(:recipient_ids) { [volunteer.id.to_s] }

        it "broadcasts ok and sends to preselected users" do
          expect { subject.call }.to broadcast(:ok)
          expect(sent_kwargs[:recipients].map(&:id)).to contain_exactly(volunteer.id)
        end
      end
    end
  end
end
