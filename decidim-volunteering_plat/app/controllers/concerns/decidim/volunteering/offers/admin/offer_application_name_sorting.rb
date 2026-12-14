# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Name columns are encrypted, so alphabetical order is applied in Ruby on the offer's filtered rows.
        # Date, status and position sorts stay in SQL.
        module OfferApplicationNameSorting
          extend ActiveSupport::Concern

          private

          def filtered_collection
            relation = query.result
            sort = offer_application_name_sort
            return paginate(relation) unless sort

            ordered = Decidim::Volunteering::Offers::OfferApplicationNameOrder.order_relation(
              relation,
              attribute: sort[:attribute],
              direction: sort[:direction],
              secondary: sort[:attribute] == :first_name ? :last_name : :first_name
            )
            paginate(ordered)
          end

          def offer_application_name_sort
            raw = Array(ransack_params[:s]).first.to_s.strip.downcase
            match = raw.match(/\A(first_name|last_name)\s+(asc|desc)\z/)
            return { attribute: match[1].to_sym, direction: match[2].to_sym } if match
            return if raw.present?

            default_offer_application_name_sort
          end

          def default_offer_application_name_sort
            nil
          end
        end
      end
    end
  end
end
