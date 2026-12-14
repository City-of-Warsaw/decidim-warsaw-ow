# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"

# TC-OFR-144: the public organizers list and the organizer profile redirected anonymous users to the sign in page,
# because admin route constraints mounted under "/:locale" called warden.authenticate! for public paths.
RSpec.describe "Anonymous access to public organizer pages" do # rubocop:disable RSpec/DescribeClass
  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:verifier) { create(:user, :admin, :confirmed, organization:) }
  let(:institution) { create(:institution, :confirmed, :verified, organization:, verifier:) }

  before do
    # rubocop:disable RSpec/AnyInstance -- the test environment has no compiled assets, so the pages are not rendered
    # and only the access is checked.
    allow_any_instance_of(Decidim::Volunteering::Institutions::InstitutionsController)
      .to receive(:default_render) { |controller| controller.head(:ok) }
    # rubocop:enable RSpec/AnyInstance
    host! organization.host
  end

  it "opens the organizers list" do
    get "/pl/organizatorzy"
    expect(response).to have_http_status(:ok)
  end

  it "opens the organizer profile" do
    get "/pl/organizatorzy/#{institution.id}"
    expect(response).to have_http_status(:ok)
  end

  it "keeps admin pages behind the sign in page" do
    get "/pl/admin/menus"
    expect(response).to redirect_to(%r{/users/sign_in})
  end
end
