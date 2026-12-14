# frozen_string_literal: true

require "rails_helper"

RSpec.describe Decidim::AdminDashboardRoutes do
  describe ".allow?" do
    let(:constraint) { instance_double(Decidim::Admin::OrganizationDashboardConstraint, matches?: true) }

    before do
      allow(Decidim::Admin::OrganizationDashboardConstraint).to receive(:new).and_return(constraint)
    end

    def request_for(script_name:, path_info:)
      ActionDispatch::Request.new(Rack::MockRequest.env_for(path_info, "SCRIPT_NAME" => script_name))
    end

    context "with a public path under a locale mount" do
      let(:request) { request_for(script_name: "/pl", path_info: "/organizatorzy") }

      it "rejects the route without authenticating the user" do
        expect(described_class.allow?(request)).to be(false)
        expect(Decidim::Admin::OrganizationDashboardConstraint).not_to have_received(:new)
      end
    end

    context "with a public path under the application root" do
      let(:request) { request_for(script_name: "", path_info: "/oferty") }

      it "rejects the route without authenticating the user" do
        expect(described_class.allow?(request)).to be(false)
        expect(Decidim::Admin::OrganizationDashboardConstraint).not_to have_received(:new)
      end
    end

    context "with an admin path under a locale mount" do
      let(:request) { request_for(script_name: "/pl", path_info: "/admin/menus") }

      it "delegates to the organization dashboard constraint" do
        expect(described_class.allow?(request)).to be(true)
        expect(Decidim::Admin::OrganizationDashboardConstraint).to have_received(:new).with(request)
      end
    end

    context "with a knowledge path under a locale mount" do
      let(:request) { request_for(script_name: "/pl", path_info: "/knowledge/bulk_restore") }

      it "delegates to the organization dashboard constraint" do
        expect(described_class.allow?(request)).to be(true)
      end
    end

    context "with a path inside the admin engine" do
      let(:request) { request_for(script_name: "/pl/admin", path_info: "/volunteering/institutions") }

      it "delegates to the organization dashboard constraint" do
        expect(described_class.allow?(request)).to be(true)
        expect(Decidim::Admin::OrganizationDashboardConstraint).to have_received(:new).with(request)
      end
    end
  end
end
