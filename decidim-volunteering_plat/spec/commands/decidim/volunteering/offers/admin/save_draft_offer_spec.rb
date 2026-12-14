# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers
  describe Admin::SaveDraftOffer do
    subject { described_class.new(form, questionnaire_form) }

    let(:organization) { create(:organization, available_locales: [:en, :pl]) }
    let(:institution) { create(:institution, :confirmed, organization: organization) }
    let(:current_user) { create(:user, :confirmed, organization: organization) }

    let(:questionnaire_form) { nil }
    let(:invalid) { false }

    let(:tasks) do
      [
        { "title" => { "en" => "First task", "pl" => "Pierwsze zadanie" } }
      ]
    end

    let(:tasks_to_persist) do
      tasks.map do |task|
        Decidim::Volunteering::Offers::Admin::TaskForm.from_params(task)
      end
    end

    let(:form) do
      double(
        current_organization: organization,
        current_user: current_user,
        invalid?: invalid,
        title: { en: "Draft Offer Title", pl: "Tytuł Oferty Roboczej" },
        description: { en: "Draft description", pl: "Opis roboczy" },
        registration_method: :decidim_form,
        registration_extra_data: nil,
        recipients: ["individuals"],
        recipients_type: "individuals",
        offer_types: [:once],
        visibility_start_date: 1.day.from_now,
        visibility_end_date: 10.days.from_now,
        format_visibility_end_date: 10.days.from_now,
        engagement_time: :determined_individually,
        engagement_time_guidelines: { en: "", pl: "" },
        location_type: :online,
        volunteer_age: 18,
        contact_email: "contact@example.org",
        contact_phone_number: "+48123456789",
        volunteer_benefits: [],
        publication_method: nil,
        positions_enabled: false,
        decidim_volunteering_institution_id: institution.id,
        group_min_size: nil,
        group_max_size: nil,
        modules: [],
        parent_offer: nil,
        categories: [],
        tasks_to_persist: tasks_to_persist,
        additional_requirements_to_persist: [],
        positions_to_persist: [],
        extra_benefits_to_persist: [],
        add_documents: [],
        add_attachments: [],
        attachments: [],
        add_photos: [],
        email_registration?: false,
        url_registration?: false,
        context: {}
      )
    end

    before do
      allow(current_user).to receive(:organizer?).and_return(true)
      allow(current_user).to receive(:institution).and_return(institution)
    end

    describe "#call" do
      context "when the form has at least one field filled" do
        it "creates a draft offer" do
          expect { subject.call }.to change(::Decidim::Volunteering::Offer, :count).by(1)
        end

        it "broadcasts :ok" do
          expect { subject.call }.to broadcast(:ok)
        end

        it "creates the offer with draft status" do
          subject.call
          offer = ::Decidim::Volunteering::Offer.last
          expect(offer.status).to eq("draft")
        end

        it "creates the tasks" do
          subject.call
          offer = ::Decidim::Volunteering::Offer.last
          expect(offer.tasks.count).to eq(1)
          expect(offer.tasks.first.title).to eq(tasks.first["title"])
        end
      end

      context "when no fields are filled" do
        let(:form) do
          double(
            current_organization: organization,
            current_user: current_user,
            invalid?: false,
            title: { en: "", pl: "" },
            description: { en: "", pl: "" },
            registration_method: nil,
            recipients: [],
            recipients_type: nil,
            offer_types: [],
            visibility_start_date: nil,
            visibility_end_date: nil,
            location_type: nil,
            contact_email: nil,
            contact_phone_number: nil,
            tasks_to_persist: [],
            decidim_volunteering_institution_id: institution.id,
            context: {}
          )
        end

        it "broadcasts :invalid with :no_fields_filled" do
          expect { subject.call }.to broadcast(:invalid, :no_fields_filled)
        end

        it "does not create an offer" do
          expect { subject.call }.not_to change(::Decidim::Volunteering::Offer, :count)
        end
      end

      context "when the institution is not verified" do
        let(:unverified_institution) { create(:institution, status: "new", organization: organization) }

        before do
          allow(current_user).to receive(:institution).and_return(unverified_institution)
        end

        it "broadcasts :invalid with :institution_not_verified" do
          expect { subject.call }.to broadcast(:invalid, :institution_not_verified)
        end
      end

      context "when title is empty" do
        let(:form) do
          double(
            current_organization: organization,
            current_user: current_user,
            invalid?: false,
            title: { en: "", pl: "" },
            description: { en: "Some description", pl: "Jakiś opis" },
            registration_method: nil,
            recipients: [],
            recipients_type: nil,
            offer_types: [],
            visibility_start_date: nil,
            visibility_end_date: nil,
            format_visibility_end_date: nil,
            engagement_time: nil,
            engagement_time_guidelines: { en: "", pl: "" },
            location_type: nil,
            volunteer_age: nil,
            contact_email: nil,
            contact_phone_number: nil,
            volunteer_benefits: [],
            publication_method: nil,
            positions_enabled: false,
            decidim_volunteering_institution_id: institution.id,
            group_min_size: nil,
            group_max_size: nil,
            modules: [],
            parent_offer: nil,
            categories: [],
            tasks_to_persist: [],
            additional_requirements_to_persist: [],
            positions_to_persist: [],
            extra_benefits_to_persist: [],
            add_documents: [],
            add_attachments: [],
            attachments: [],
            add_photos: [],
            email_registration?: false,
            url_registration?: false,
            context: {}
          )
        end

        it "creates an offer with default title including timestamp" do
          subject.call
          offer = ::Decidim::Volunteering::Offer.last
          expect(offer.title["pl"]).to include("Oferta robocza")
        end
      end
    end
  end
end
