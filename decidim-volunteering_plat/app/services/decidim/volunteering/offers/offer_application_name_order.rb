# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      # Sorts offer applications by a decrypted name and returns a relation in that order.
      # SQL cannot order the encrypted column, so the order is fixed with array_position.
      class OfferApplicationNameOrder
        def self.order_relation(relation, attribute:, direction: :asc, secondary: nil)
          records = relation.unscope(:order).to_a.uniq(&:id)
          relation_for(records, attribute:, direction:, secondary:, model: relation.klass)
        end

        def self.relation_for(records, attribute:, direction: :asc, secondary: nil, model: OfferApplication)
          preserve(sort(records, attribute:, direction:, secondary:), model:)
        end

        def self.preserve(records, model: OfferApplication)
          ids = records.map(&:id)
          return model.none if ids.empty?

          quoted_ids = ids.map(&:to_i).join(",")
          model.where(id: ids).order(
            Arel.sql("array_position(ARRAY[#{quoted_ids}]::bigint[], #{model.table_name}.id)")
          )
        end

        def self.sort(records, attribute:, direction: :asc, secondary: nil)
          descending = direction.to_sym == :desc
          records.sort do |left, right|
            comparison = compare(left, right, attribute)
            comparison = compare(left, right, secondary) if comparison.zero? && secondary && secondary != attribute
            comparison = left.id <=> right.id if comparison.zero?
            descending ? -comparison : comparison
          end
        end

        def self.compare(left, right, attribute)
          NameBlindIndex.normalize(left.public_send(attribute)) <=> NameBlindIndex.normalize(right.public_send(attribute))
        end
      end
    end
  end
end
