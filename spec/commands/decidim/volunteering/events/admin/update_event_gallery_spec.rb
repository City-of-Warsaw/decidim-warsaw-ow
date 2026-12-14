# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/events/test/factories"

# WUM-2819: Decidim 0.32 attachment_cleanup! removes every attachment the form does not keep, but the event form keeps
# only documents, so saving an event silently deleted its gallery photos. Found in the review of WUM-2819.
RSpec.describe Decidim::Volunteering::Events::Admin::UpdateEvent do
  let(:current_user) { partner }
  let(:current_organization) { organization }

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:partner) { create(:user, :confirmed, organization:) }
  let(:event) do
    create(:event, :email_registration, organization:, user: partner, event_start_date: 5.days.from_now, event_end_date: 5.days.from_now)
  end
  let!(:photo) { create(:attachment, :with_image, attached_to: event) }
  let!(:document) { create(:attachment, :with_pdf, attached_to: event) }
  let(:form) do
    Decidim::Volunteering::Events::Admin::EventForm.from_model(event).with_context(current_organization: organization, current_user: partner)
  end
  let(:questionnaire_form) { Decidim::Forms::Admin::QuestionnaireForm.new }

  before do
    # The edit page sends back the ids of the kept photos and documents.
    form.photos = [photo.id.to_s]
    form.documents = [document.id.to_s]
    allow(form).to receive(:invalid?).and_return(false)
    allow(questionnaire_form).to receive(:invalid?).and_return(false)
  end

  it "keeps the gallery photos and the documents when the event is saved" do
    result = nil
    described_class.call(form, questionnaire_form, event) do
      on(:ok) { result = :ok }
      on(:invalid) { result = :invalid }
    end

    expect(result).to eq(:ok)
    expect(Decidim::Attachment.where(id: [photo.id, document.id]).count).to eq(2)
  end
end
