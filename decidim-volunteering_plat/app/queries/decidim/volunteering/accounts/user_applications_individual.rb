# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      class UserApplicationsIndividual < Decidim::Query
        def initialize(filters = {}, current_user = nil)
          @filters = filters || {}
          @current_user = current_user
        end

        def query
          offers_query = Decidim::Volunteering::Offers::OfferApplication
                           .joins(:offer)
                           .where(user: @current_user)
                           .where.not(offer: { status: "deleted" })
          offers_query = filter_by_status(offers_query)
          filter_by_recipient(offers_query)
        end

        def filter_by_status(query)
          return query.completed if @filters[:application_status].presence == "completed"

          query = query.where("application_status = ?", @filters[:application_status]) if @filters[:application_status].presence
          query
        end

        def filter_by_recipient(query)
          query.individual_application
        end
      end
    end
  end
end
