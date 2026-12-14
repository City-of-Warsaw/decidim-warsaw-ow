# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "rspec/cells"

# WUM-2829: Decidim::CellsPaginateHelper looked up the paginator with the "../views/" prefix, which Rails 8.1
# no longer resolves. The notifications page failed for a user with more than one page of notifications.
# Found by e2e case TC-UX-085.
RSpec.describe Decidim::Volunteering::NotificationsCell, type: :cell do
  controller Decidim::NotificationsController

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:user) { create(:user, :confirmed, organization:) }
  let(:resource) { create(:user, :confirmed, organization:) }

  before do
    allow(controller).to receive(:current_organization).and_return(organization)
    allow(controller).to receive(:current_user).and_return(user)
    # The test environment has no compiled assets; icons are not under test.
    allow(Shakapacker.manifest).to receive(:lookup!).and_return("/packs/test.svg")
    # Pagination links are built from the current route.
    controller.request.path_parameters = { controller: "decidim/notifications", action: "index", locale: "pl" }
    create_list(:notification, 51, user:, resource:)
  end

  it "renders the pagination of a second page of notifications" do
    html = cell("decidim/volunteering/notifications", user).call.to_s

    expect(html).to include("data-pagination")
  end

  # WUM-2829 retest: the "results per page" selector had no effect, the page size was fixed at 50.
  describe "page size" do
    subject(:page_size) { cell("decidim/volunteering/notifications", user).send(:notifications).size }

    # The selector shows Decidim::Paginable::OPTIONS.first when nothing is chosen; the list must match it.
    it "shows the selector default by default" do
      expect(page_size).to eq(Decidim::Paginable::OPTIONS.first)
    end

    it "shows the number chosen in the selector" do
      controller.params[:per_page] = "50"

      expect(page_size).to eq(50)
    end

    it "ignores a page size outside the selector options" do
      controller.params[:per_page] = "1000"

      expect(page_size).to eq(Decidim::Paginable::OPTIONS.first)
    end
  end
end
