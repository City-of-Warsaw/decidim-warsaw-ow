# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      # Confirmed subscriptions that should hear about an offer.
      #
      # A subscription matches when its offer type matches and either its districts overlap the
      # offer location or it shares a category with the offer. District-only subscriptions have no
      # category rows, so categories are left-joined. An exact address stores the district in
      # address_district and leaves districts empty, so both fields count as the offer location.
      #
      # districts, category_ids and offer_type replace the offer's current values. ApproveOffer
      # passes the values from before an edit, to notify only subscriptions that newly match.
      class OfferSubscribers < Decidim::Query
        def initialize(offer, districts: nil, category_ids: nil, offer_type: nil)
          @offer = offer
          @districts = districts
          @category_ids = category_ids
          @offer_type = offer_type
        end

        def query
          scope = Decidim::Volunteering::Offers::OfferSubscription
                  .left_outer_joins(:subscriber, :categories)
                  .where.not(decidim_volunteering_offer_subscriptions: { confirmed_at: nil })
                  .where(decidim_volunteering_offer_subscriptions: { offer_type: resolved_offer_type })

          return scope.none if match_clauses.empty?

          # Category's default order would make SELECT DISTINCT invalid once this relation is a subquery.
          scope.where(match_clauses.join(" OR "), match_binds).reorder(nil).distinct
        end

        private

        def resolved_offer_type
          return @offer_type if @offer_type.present?

          @offer.group_offer? ? "groups" : "individuals"
        end

        def location_districts
          source = if @districts.nil?
                     Array(@offer.districts) + [@offer.address_district]
                   else
                     @districts
                   end
          Array(source).compact_blank.uniq
        end

        def resolved_category_ids
          ids = @category_ids.nil? ? @offer.category_ids : @category_ids
          Array(ids).compact_blank
        end

        def match_clauses
          clauses = []
          clauses << "decidim_volunteering_offer_subscriptions.districts && ARRAY[:districts]::varchar[]" if location_districts.any?
          clauses << "decidim_volunteering_offer_categories.id IN (:category_ids)" if resolved_category_ids.any?
          clauses
        end

        def match_binds
          binds = {}
          binds[:districts] = location_districts if location_districts.any?
          binds[:category_ids] = resolved_category_ids if resolved_category_ids.any?
          binds
        end
      end
    end
  end
end
