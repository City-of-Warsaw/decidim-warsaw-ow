# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class RecommendedOffers < Decidim::Query

        OFFERS_LIMIT = 6.freeze

        def initialize(organization, offer)
          @organization = organization
          @offer = offer
        end

        def query(limit: OFFERS_LIMIT)
          base_category_ids = @offer.categories.pluck(:id)
          result_ids = []

          result_ids = fill(result_ids, limit) do |exclude_ids|
            Offer.status_active
                 .where.not(id: exclude_ids + [@offer.id])
                 .merge(same_location_scope(@offer))
                 .joins(:categories)
                 .where(categories: { id: [base_category_ids] })
                 .group("#{Offer.table_name}.id")
                 .order(visibility_end_date: :asc)
          end

          result_ids = fill(result_ids, limit) do |exclude_ids|
            Offer.status_active
                 .where.not(id: exclude_ids + [@offer.id])
                 .merge(same_location_scope(@offer))
                 .order(visibility_end_date: :asc)
          end

          result_ids = fill(result_ids, limit) do |exclude_ids|
            Offer.status_active
                 .where.not(id: exclude_ids + [@offer.id])
                 .joins(:categories)
                 .where(categories: { id: [base_category_ids] })
                 .group("#{Offer.table_name}.id")
                 .order(visibility_end_date: :asc)
          end

          result_ids = fill(result_ids, limit) do |exclude_ids|
            Offer.status_active
                 .where.not(id: exclude_ids + [@offer.id])
                 .order(visibility_end_date: :asc)
          end

          offers = Offer.where(id: result_ids)
          order_by_ids(offers, result_ids)
        end

        private

        def fill(current_ids, limit)
          return current_ids if current_ids.size >= limit

          scope = yield(current_ids)
          needed = limit - current_ids.size
          new_ids = scope.limit(needed).pluck(:id)

          current_ids + new_ids
        end

        def same_location_scope(offer)
          case offer.location_type
          when "online"
            Offer.where(location_type: :online)
          when "exact_address"
            if offer.address_district.present?
              Offer.where(location_type: :exact_address).where(address_district: offer.address_district)
                   .or(Offer.where(location_type: :districts).where("districts && ARRAY[?]::varchar[]", [offer.address_district]))
            else
              Offer.where(location_type: :exact_address)
            end
          when "away"
            Offer.where(location_type: :away)
          when "districts"
            return Offer.none if offer.districts.blank?

            Offer.where(location_type: :districts).where("districts && ARRAY[?]::varchar[]", offer.districts)
                 .or(Offer.where(location_type: :exact_address).where(address_district: offer.districts))
          else
            Offer.none
          end
        end

        def order_by_ids(relation, ids)
          return relation.none if ids.empty?

          relation.order(
            Arel.sql("array_position(ARRAY[#{ids.join(',')}], #{Offer.table_name}.id)")
          )
        end
      end
    end
  end
end
