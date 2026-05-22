# frozen_string_literal: true

module Decidim
  module Volunteering
    module Shared
      module WhyJoinUs
        class ActiveOffersCell < Decidim::ViewModel

          def show
            cell "decidim/volunteering/shared/why_join_us_card", { counter: offer_count, counter_text: t("counter_text", scope:), subtext: t("subtext", scope:, count: categories_count)}
          end

          def scope
            "decidim.volunteering.content_blocks.why_join_us.offers"
          end

          def offers
            @offers ||= Decidim::Volunteering::Offers::OrganizationActiveOffers.new(current_organization).query
          end

          def offer_count
            offers.count
          end

          def categories_count
            @categories_count ||= offers.joins(:offer_categories)
                                        .distinct
                                        .count(:decidim_volunteering_offer_category_id)
          end
        end
      end
    end
  end
end
