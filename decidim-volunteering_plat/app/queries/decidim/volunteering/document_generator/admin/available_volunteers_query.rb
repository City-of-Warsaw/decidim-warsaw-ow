# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Query class for retrieving available volunteers for document generation
        class AvailableVolunteersQuery
          def initialize(offer)
            @offer = offer
          end

          def query
            return Decidim::Volunteering::Offers::OfferApplication.none unless @offer.present?

            @offer.applications
                  .joins(:user)
                  .joins("LEFT JOIN decidim_volunteering_user_additional_data ON decidim_volunteering_user_additional_data.decidim_user_id = decidim_users.id")
                  .includes(:user, :offer_application_tags, :offer_application_positions)
                  .where(application_status: ['accepted', 'rejected'])
                  .order('decidim_volunteering_user_additional_data.first_name, decidim_volunteering_user_additional_data.last_name')
          end

          private

          attr_reader :offer
        end
      end
    end
  end
end
