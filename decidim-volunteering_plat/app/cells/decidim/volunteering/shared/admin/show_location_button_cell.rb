# frozen_string_literal: true

module Decidim
  module Volunteering
    module Shared
      module Admin
        class ShowLocationButtonCell < Decidim::ViewModel

          def building_number_label
            options.dig(:labels, :building_number)
          end

          def city_label
            options.dig(:labels, :city)
          end

          def postal_code_label
            options.dig(:labels, :postal_code)
          end

          def street_label
            options.dig(:labels, :street)
          end

          def tooltip_message
            t("decidim.admin.shared.location_preview.show_on_map_tooltip_message",
              street: street_label,
              building_number: building_number_label,
              city: city_label,
              postal_code: postal_code_label
            )
          end
        end
      end
    end
  end
end
