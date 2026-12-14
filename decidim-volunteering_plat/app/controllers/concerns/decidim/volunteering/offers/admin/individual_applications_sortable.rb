# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module IndividualApplicationsSortable
          extend ActiveSupport::Concern
          included do
            include Decidim::VolunteeringPlat::Sortable

            def default_sort_option
              :first_name_asc
            end

            def sort_options
              [:first_name_asc, :first_name_desc, :last_name_asc, :last_name_desc, :offer_positions_asc, :offer_positions_desc]
            end

            def order(applications)
              case sort_name
              when :first_name
                Decidim::Volunteering::Offers::OfferApplicationNameOrder.order_relation(applications, attribute: :first_name, direction: sort_dir || :asc, secondary: :last_name)
              when :last_name
                Decidim::Volunteering::Offers::OfferApplicationNameOrder.order_relation(applications, attribute: :last_name, direction: sort_dir || :asc, secondary: :first_name)
              when :offer_positions
                applications.sort_by_offer_positions(sort_dir || :asc)
              else
                applications.sort_by_publish_date(sort_dir || :desc)
              end
            end
          end
        end
      end
    end
  end
end
