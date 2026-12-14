# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"

# WUM-2826: deleting the draft raises NoMethodError in the search index callback, which publish_draft! must
# tolerate. The rescue matched the Ruby 3.3 message text, and Ruby 3.4 changed it, so approving organization
# changes ended with HTTP 500. Found by e2e case TC-ORG-043.
RSpec.describe Decidim::Volunteering::Institutions::Institution do
  describe "#publish_draft!" do
    let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
    let!(:main_institution) { create(:institution, :requires_validation, organization:, description: { "pl" => "Stary opis" }) }
    let!(:draft) { main_institution.create_draft_version }

    before { draft.update!(description: { "pl" => "Nowy opis" }) }

    it "copies the draft to the main institution and removes the draft" do
      expect(draft.publish_draft!).to be(true)
      expect(main_institution.reload.description["pl"]).to eq("Nowy opis")
      expect(main_institution.status).to eq("requires_validation")
      expect(described_class.exists?(draft.id)).to be(false)
    end
  end
end
