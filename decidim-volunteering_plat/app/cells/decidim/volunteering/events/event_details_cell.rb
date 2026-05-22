# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class EventDetailsCell < Decidim::ViewModel

        def address
          {
            full_street_name: model.full_street_name,
            zip_code: model.formatted_postal_code,
            city: model.city,
            latitude: model.latitude,
            longitude: model.longitude
          }
        end

      end
    end
  end
end
