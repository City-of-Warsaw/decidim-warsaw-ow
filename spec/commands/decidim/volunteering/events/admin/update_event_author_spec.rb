# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/events/test/factories"

# WUM-2824: an administrator editing a Partner's event must not become its author, or the Partner loses the event
# from the panel together with its participants and messages. Found by e2e case TC-WYD-110.
RSpec.describe Decidim::Volunteering::Events::Admin::UpdateEvent do
  # The command reads current_user and current_organization from its caller, as the controller provides them.
  let(:current_user) { admin }
  let(:current_organization) { organization }

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:partner) { create(:user, :confirmed, organization:) }
  let(:admin) { create(:user, :admin, :confirmed, organization:) }
  let(:event) do
    create(:event, :email_registration, organization:, user: partner, event_start_date: 5.days.from_now, event_end_date: 5.days.from_now)
  end
  let(:form) do
    Decidim::Volunteering::Events::Admin::EventForm.from_model(event).with_context(current_organization: organization, current_user: admin)
  end
  let(:questionnaire_form) { Decidim::Forms::Admin::QuestionnaireForm.new }

  before do
    # The form content is not under test here: only who owns the event after saving.
    allow(form).to receive(:invalid?).and_return(false)
    allow(questionnaire_form).to receive(:invalid?).and_return(false)
  end

  it "keeps the Partner as the author when an administrator saves the event" do
    result = nil
    described_class.call(form, questionnaire_form, event) do
      on(:ok) { result = :ok }
      on(:invalid) { result = :invalid }
    end
    expect(result).to eq(:ok)
    expect(event.reload.user).to eq(partner)
  end
end
