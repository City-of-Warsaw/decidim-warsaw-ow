# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module ApplicationHelper

        include Decidim::VolunteeringPlat::TagsHelper

        def layout_switcher
          options = [
            { label: I18n.t("table", scope: "decidim.volunteering.offers.offers_layout_variant"), value: "table-layout" },
            { label: I18n.t("list", scope: "decidim.volunteering.offers.offers_layout_variant"), value: "list-layout" }
          ].each { |option| option[:checked] = option[:value] == selected_layout }
          switch_radio_tag(:layout_variant, options, { id: "ow-layout-switcher" })
        end

        def geocoded_offers(offers)
          offers.map do |offer|
            offer.as_json.merge({
              title: translated_attribute(offer.title),
              url: offer_path(offer),
              full_street_name: offer.full_street_name,
              address_district: offer.address_district.present? ? t("decidim.volunteering_plat.districts.warsaw.#{offer.address_district}") : ""
            })
          end
        end

        def selected_layout
          return cookies[:offers_layout] if cookies[:offers_layout].present?

          "table-layout"
        end
      end
    end
  end
end
