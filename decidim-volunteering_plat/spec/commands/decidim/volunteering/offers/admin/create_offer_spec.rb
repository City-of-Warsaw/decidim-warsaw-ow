# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers
  describe Admin::CreateOffer do
    subject { described_class.new(form) }

    let(:organization) { create(:organization, available_locales: [:en]) }
    let(:current_user) { create(:user, :admin, :confirmed, organization:) }
    let(:invalid) { false }
    let(:tasks) do
      [
        {
          "title" => { "en" => "First task" }
        },
        {
          "title" => { "en" => "Second task" }
        }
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
        invalid?: invalid,
        title: { en: "title" },
        description: { en: "description" },
        registration_method: :decidim_form,
        registration_extra_data: "registration_extra_data",
        recipients: [:individuals],
        offer_types: [:once],
        visibility_start_date: 1.day.ago,
        format_visibility_end_date: 1.day.from_now,
        # visibility_end_date: 1.day.from_now,
        engagement_time: :determined_individually,
        engagement_time_guidelines: "",
        location_type: :away,
        volunteer_age: Decidim::Volunteering::Offer::VOLUNTEER_AGE[:gt_18],
        contact_email: "contact_email@example.org",
        contact_phone_number: "+34972972972",
        tasks_to_persist:,
        additional_requirements_to_persist: [],
        add_documents: [],
        add_attachments: [],
        attachments: [],
        add_photos: []
      )
    end

    context "when the form is not valid" do
      let(:invalid) { true }

      it "is not valid" do
        expect { subject.call }.to broadcast(:invalid)
      end
    end

    context "when everything is ok" do
      let(:offer) { ::Decidim::Volunteering::Offer.last }

      it "creates the offer" do
        expect { subject.call }.to change(::Decidim::Volunteering::Offer, :count).by(1)
      end

      it "sets the tasks" do
        subject.call

        offer.tasks.each_with_index do |task, index|
          expect(task.title).to eq(tasks[index]["title"])
        end
      end

      it "sets the questionnaire for registrations" do
        subject.call
        expect(offer.questionnaire).to be_a(Decidim::Forms::Questionnaire)
      end

      it "is created as unpublished"
      #  do
      #   subject.call

      #   expect(offer).not_to be_published
      # end

      it "traces the action", versioning: true do
        expect(Decidim.traceability)
          .to receive(:create!)
          .with(::Decidim::Volunteering::Offer, current_user, kind_of(Hash), visibility: "all")
          .and_call_original

        expect { subject.call }.to change(Decidim::ActionLog, :count)
        action_log = Decidim::ActionLog.last
        expect(action_log.version).to be_present
      end
    end
  end
end
