# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Sorts a relation by the decrypted profile last name, then first name.
      # SQL cannot order those columns, so the order is fixed with array_position.
      class ProfileNameOrder
        def self.order_relation(relation, last_name:, first_name:, direction: :asc, prefix: nil)
          records = relation.unscope(:order).to_a.uniq(&:id)
          sorted = sort_records(records, last_name:, first_name:, direction:, prefix:)
          Offers::OfferApplicationNameOrder.preserve(sorted, model: relation.klass)
        end

        def self.sort_records(records, last_name:, first_name:, direction: :asc, prefix: nil)
          descending = direction.to_s.casecmp("desc").zero?
          records.sort do |left, right|
            prefix_comparison = prefix ? prefix.call(left) <=> prefix.call(right) : 0
            next prefix_comparison unless prefix_comparison.zero?

            comparison = compare(left, right, last_name)
            comparison = compare(left, right, first_name) if comparison.zero?
            comparison = left.id <=> right.id if comparison.zero?
            descending ? -comparison : comparison
          end
        end

        def self.compare(left, right, reader)
          Offers::NameBlindIndex.normalize(reader.call(left)) <=> Offers::NameBlindIndex.normalize(reader.call(right))
        end
      end
    end
  end
end
