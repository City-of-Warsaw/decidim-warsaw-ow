# frozen_string_literal: true

require "rails_helper"

# WUM-2825: Ransack 4 (since the Decidim 0.30.9 step of the upgrade) needs an explicit allowlist of searchable
# attributes. Message, survey, position and tag lists build their search and column sorting with ransack, which
# raised without it (HTTP 500).
# Found by e2e cases TC-WYD-339 and TC-MOD-054.
RSpec.describe Decidim::Volunteering::Ransackable do
  [
    Decidim::Volunteering::Messaging::Message,
    Decidim::Volunteering::Offers::OfferSurvey,
    Decidim::Volunteering::Position,
    Decidim::Volunteering::Offers::OfferTag
  ].each do |model|
    it "builds a search for #{model.name}" do
      expect { model.ransack("search" => "abc", "s" => "created_at desc").result.to_a }.not_to raise_error
    end
  end
end
