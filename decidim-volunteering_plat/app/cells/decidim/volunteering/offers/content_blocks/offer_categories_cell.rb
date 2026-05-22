# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module ContentBlocks
        class OfferCategoriesCell < Decidim::ViewModel

          include Decidim::VolunteeringPlat::TagsHelper

          def initialize(*)
            super
            @unique_id = SecureRandom.hex(6)
          end

          def scope
            "decidim.volunteering.offers.content_blocks.offer_categories"
          end

          def categories
            locale = Decidim::ALLOWED_LOCALES.include?(I18n.locale.to_s) ? I18n.locale.to_s : "pl"
            @categories ||= Decidim::Volunteering::Offers::Category
                              .order(weight: :asc)
                              .order(Arel.sql("title->>'#{locale}'") => :asc)
          end

          def component_id
            "categories-#{@unique_id}"
          end

          def switcher
            options = [
              { label: I18n.t("individual_offers", scope:), value: "individual", checked: true },
              { label: I18n.t("group_offers", scope:), value: "group" }
            ]
            switch_radio_tag(:layout_variant, options, { id: "categories-switcher-#{component_id}" })
          end
        end
      end
    end
  end
end
