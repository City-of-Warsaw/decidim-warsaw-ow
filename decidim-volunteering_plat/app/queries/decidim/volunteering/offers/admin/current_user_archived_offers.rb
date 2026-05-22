# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class CurrentUserArchivedOffers < Decidim::Query

          def self.for(organization, current_user)
            new(organization, current_user).query
          end

          def initialize(organization, current_user)
            @organization = organization
            @current_user = current_user
          end

          def query
            base_query = Decidim::Volunteering::Offer.where(organization: @organization).status_archived
            base_query = base_query.where(institution: @current_user.institution) if @current_user.organizer?
            base_query
          end
        end
      end
    end
  end
end
