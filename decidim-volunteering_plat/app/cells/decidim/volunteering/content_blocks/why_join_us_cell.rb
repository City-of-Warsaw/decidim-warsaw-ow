# frozen_string_literal: true

module Decidim
  module Volunteering
    module ContentBlocks
      class WhyJoinUsCell < Decidim::ViewModel

        def scope
          "decidim.volunteering.content_blocks.why_join_us"
        end

        def offers
          @offers ||= Decidim::Volunteering::Offers::OrganizationActiveOffers.new(current_organization).query
        end

        def completed_events
          model.settings.completed_events
        end
      end
    end
  end
end
