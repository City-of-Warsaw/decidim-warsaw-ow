# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/events/test/factories"

# WUM-2835: a Partner opened the participant list, the participant details and the duplicate form of another Partner's
# event under a direct address, saved the copy as an own event and could target another Partner's event in a message to
# many events. Found by e2e cases TC-WYD-159, TC-WYD-169, TC-WYD-289 and TC-WYD-290.
RSpec.describe "Partner access to events of another Partner" do # rubocop:disable RSpec/DescribeClass
  include Warden::Test::Helpers

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:partner_a) { partner }
  let(:partner_b) { partner }
  let(:event_a) { create(:event, :email_registration, organization:, user: partner_a) }
  let(:event_b) { create(:event, :email_registration, organization:, user: partner_b) }
  let(:volunteer) { create(:user, :confirmed, organization:, roles: ["vplat_volunteer"]) }
  let!(:participant_a) do
    create(:event_application, event: event_a, user: volunteer, first_name: "Anna", last_name: "Poufna")
  end
  let(:base) { "/pl/admin/volunteering" }

  def partner
    create(:user, :confirmed, :admin_terms_accepted, organization:, roles: ["vplat_partner"])
  end

  before do
    # rubocop:disable RSpec/AnyInstance -- the test environment has no compiled assets, so the pages are not rendered
    # and only the access is checked.
    [
      Decidim::Volunteering::Events::Admin::EventsController,
      Decidim::Volunteering::Events::Admin::EventParticipantDetailsController,
      Decidim::Volunteering::Events::Admin::EventDuplicateController,
      Decidim::Volunteering::Events::Admin::MessagesController
    ].each { |controller| allow_any_instance_of(controller).to receive(:default_render) { |c| c.head(:ok) } }
    # rubocop:enable RSpec/AnyInstance
    host! organization.host
  end

  after { Warden.test_reset! }

  describe "participant list" do
    it "opens for the author of the event" do
      login_as partner_a, scope: :user
      get "#{base}/events/#{event_a.id}/participants"
      expect(response).to have_http_status(:ok)
    end

    it "is denied to another Partner" do
      login_as partner_b, scope: :user
      get "#{base}/events/#{event_a.id}/participants"
      expect(response).not_to have_http_status(:ok)
    end
  end

  describe "participant details" do
    it "open for the author of the event" do
      login_as partner_a, scope: :user
      get "#{base}/events/#{event_a.id}/participants/#{participant_a.id}/details"
      expect(response).to have_http_status(:ok)
    end

    it "are denied to another Partner" do
      login_as partner_b, scope: :user
      get "#{base}/events/#{event_a.id}/participants/#{participant_a.id}/details"
      expect(response).not_to have_http_status(:ok)
    end

    it "are not shown for a participant of another event under the Partner's own event" do
      login_as partner_b, scope: :user
      get "#{base}/events/#{event_b.id}/participants/#{participant_a.id}/details"
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "duplicating" do
    it "opens the form for the author of the event" do
      login_as partner_a, scope: :user
      get "#{base}/events/#{event_a.id}/duplicate/new"
      expect(response).to have_http_status(:ok)
    end

    it "denies the form to another Partner" do
      login_as partner_b, scope: :user
      get "#{base}/events/#{event_a.id}/duplicate/new"
      expect(response).not_to have_http_status(:ok)
    end

    it "does not save a copy for another Partner" do
      event_a
      login_as partner_b, scope: :user
      expect do
        post "#{base}/events/#{event_a.id}/duplicate", params: { event: { title: { pl: "Kopia" } } }
      end.not_to change(Decidim::Volunteering::Event, :count)
    end
  end

  describe "message to many events" do
    it "skips the events of another Partner" do
      event_b
      login_as partner_b, scope: :user
      post "#{base}/messages", params: { message: { title: "Temat", content: "Treść", event_ids: [event_a.id.to_s] } }
      expect(Decidim::Volunteering::Messaging::Message.where(scope: "event", scope_id: event_a.id)).to be_empty
    end
  end
end
