# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/events/test/factories"

# WUM-2836: requirement 4.4.5 says the portal search finds events by title, organizer name and description, but the
# search index had only the title and the description. Found by e2e case TC-WYD-222.
RSpec.describe Decidim::Volunteering::Event do
  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:partner_organization) { Decidim::Volunteering::PartnerOrganization.create!(name: "Fundacja Partnerska Testowa", organization:) }
  let(:partner) do
    create(:user, :confirmed, organization:, roles: ["vplat_partner"]).tap do |user|
      Decidim::Volunteering::Accounts::UserAdditionalData.create!(user:, organization:, partner_organization:, first_name: "Paula", last_name: "Partner")
    end
  end
  let!(:event) { create(:event, :email_registration, organization:, user: partner) }

  it "indexes the organizer name for the portal search in every locale" do
    resources = Decidim::SearchableResource.where(resource: event)

    expect(resources.map(&:locale)).to match_array(%w(pl en))
    expect(resources.map(&:content_b)).to all(include("Fundacja Partnerska Testowa"))
  end

  it "indexes an event of an author without an organization" do
    other = create(:event, :email_registration, organization:, user: create(:user, :confirmed, organization:))

    expect(Decidim::SearchableResource.where(resource: other)).to exist
  end
end
