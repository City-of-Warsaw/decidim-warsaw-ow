# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module OfferWorkCardsFilterable
          extend ActiveSupport::Concern

          included do
            include Decidim::Volunteering::Admin::Filterable

            def filters
              [:offer_position, :task_team]
            end
          end
        end
      end
    end
  end
end
