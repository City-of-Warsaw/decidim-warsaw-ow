# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module Districts

      def self.districts
        [
          ["mokotov", I18n.t("districts.warsaw.mokotov", scope: "decidim.volunteering.offers")],
          ["praga_south", I18n.t("districts.warsaw.praga_south", scope: "decidim.volunteering.offers")],
          ["ursynow", I18n.t("districts.warsaw.ursynow", scope: "decidim.volunteering.offers")],
          ["wola", I18n.t("districts.warsaw.wola", scope: "decidim.volunteering.offers")],
          ["bielany", I18n.t("districts.warsaw.bielany", scope: "decidim.volunteering.offers")],
          ["targowek", I18n.t("districts.warsaw.targowek", scope: "decidim.volunteering.offers")],
          ["downtown", I18n.t("districts.warsaw.downtown", scope: "decidim.volunteering.offers")],
          ["bemowo", I18n.t("districts.warsaw.bemowo", scope: "decidim.volunteering.offers")],
          ["bialoleka", I18n.t("districts.warsaw.bialoleka", scope: "decidim.volunteering.offers")],
          ["ochota", I18n.t("districts.warsaw.ochota", scope: "decidim.volunteering.offers")],
          ["wawer", I18n.t("districts.warsaw.wawer", scope: "decidim.volunteering.offers")],
          ["praga_north", I18n.t("districts.warsaw.praga_north", scope: "decidim.volunteering.offers")],
          ["ursus", I18n.t("districts.warsaw.ursus", scope: "decidim.volunteering.offers")],
          ["zoliborz", I18n.t("districts.warsaw.zoliborz", scope: "decidim.volunteering.offers")],
          ["wlochy", I18n.t("districts.warsaw.wlochy", scope: "decidim.volunteering.offers")],
          ["wilanow", I18n.t("districts.warsaw.wilanow", scope: "decidim.volunteering.offers")],
          ["rembertow", I18n.t("districts.warsaw.rembertow", scope: "decidim.volunteering.offers")],
          ["wesola", I18n.t("districts.warsaw.wesola", scope: "decidim.volunteering.offers")]
        ].sort_by { |row| ActiveSupport::Inflector.transliterate(row.last).downcase }
      end
    end
  end
end
