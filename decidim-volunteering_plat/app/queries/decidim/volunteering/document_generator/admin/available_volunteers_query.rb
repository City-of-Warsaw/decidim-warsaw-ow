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

            Decidim::Volunteering::Accounts::ProfileNameOrder.order_relation(
              @offer.applications
                    .joins(:user)
                    .includes(:offer_application_tags, :offer_application_positions, user: :additional_data)
                    .where(application_status: ['accepted', 'rejected']),
              last_name: ->(application) { application.user&.additional_data&.last_name },
              first_name: ->(application) { application.user&.additional_data&.first_name }
            ).includes(:offer_application_tags, :offer_application_positions, user: :additional_data)
          end

          private

          attr_reader :offer
        end
      end
    end
  end
end
