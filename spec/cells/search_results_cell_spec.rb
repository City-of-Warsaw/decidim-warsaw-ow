# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "rspec/cells"

# WUM-2820: the search phrase in the "no results" message must be shown as text, never as HTML.
# Found by e2e case TC-UX-006.
RSpec.describe Decidim::Volunteering::Search::SearchResultsCell, type: :cell do
  controller Decidim::SearchesController

  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }

  before { allow(controller).to receive(:current_organization).and_return(organization) }

  [
    "<script>alert(1)</script>",
    "<img src=x onerror=alert(1)>"
  ].each do |payload|
    it "escapes #{payload} in the no results message" do
      html = cell("decidim/volunteering/search/search_results", {}, params: { "term" => payload }).call.to_s

      expect(html).not_to include(payload)
      expect(html).to include(ERB::Util.html_escape(payload))
    end
  end
end
