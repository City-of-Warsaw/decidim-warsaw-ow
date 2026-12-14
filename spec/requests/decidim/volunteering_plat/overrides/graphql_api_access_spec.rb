# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"

RSpec.describe Decidim::VolunteeringPlat::Overrides::GraphqlApiAccess do
  include Devise::Test::IntegrationHelpers

  let(:organization) { create(:organization) }
  let!(:volunteer) do
    create(:user, :confirmed, organization:, roles: [Decidim::VolunteeringPlat.role(:volunteer)])
  end
  let(:admin) { create(:user, :admin, :confirmed, organization:) }

  before { host! organization.host }

  def query(graphql)
    post "/api", params: { query: graphql }.to_json, headers: { "CONTENT_TYPE" => "application/json" }
    response.parsed_body
  end

  context "when not signed in" do
    it "rejects queries" do
      body = query("{ session { user { id } } }")

      expect(response).to have_http_status(:unauthorized)
      expect(body["data"]).to be_nil
    end

    it "hides GraphiQL and the documentation" do
      get "/api/graphiql"
      expect(response).to have_http_status(:unauthorized)

      get "/api/docs"
      expect(response).to have_http_status(:unauthorized)
    end
  end

  context "when signed in as a volunteer" do
    before { sign_in volunteer }

    it "rejects queries" do
      query("{ session { user { id } } }")

      expect(response).to have_http_status(:forbidden)
    end
  end

  context "when signed in as an admin" do
    before { sign_in admin }

    it "executes queries" do
      body = query("{ session { user { id } } }")

      expect(response).to have_http_status(:ok)
      expect(body.dig("data", "session", "user", "id")).to eq(admin.id.to_s)
    end

    it "does not list accounts" do
      body = query("{ users { id } }")

      expect(body.dig("data", "users")).to eq([])
    end

    it "does not look up accounts" do
      body = query(%({ byId: user(id: "#{volunteer.id}") { id } byNickname: user(nickname: "#{volunteer.nickname}") { id } }))

      expect(body["data"]).to eq("byId" => nil, "byNickname" => nil)
    end
  end

  context "when signed in as a user manager" do
    before { sign_in create(:user, :confirmed, organization:, roles: ["user_manager"]) }

    it "executes queries" do
      query("{ decidim { version } }")

      expect(response).to have_http_status(:ok)
    end
  end
end
