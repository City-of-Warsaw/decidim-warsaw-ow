# frozen_string_literal: true

module ApplicationHelper

  def privacy_policy_page
    @privacy_policy_page ||= Decidim::StaticPage.find_by(slug: "polityka-prywatnosci")
  end

  def terms_of_service_page
    @terms_of_service_page ||= Decidim::StaticPage.find_by(slug: "terms-of-service")
  end

  def city_hall_data
    {
      name: t("layouts.decidim.footer.cks_data.name"),
      street_name: t("layouts.decidim.footer.cks_data.street", street_name: "Leona Kruczkowskiego"),
      building_no: "2",
      apartment_no: "",
      zip_code: "00-412",
      city: t("common.warsaw")
    }
  end

  def city_hall_logo_path
    asset_pack_path("media/images/city_hall_logo.svg")
  end

  def city_hall_vertical_logo_path
    asset_pack_path("media/images/city_hall_vertical_logo_#{I18n.locale}.svg")
  end

  def city_hall_logo_alternative_text
    t("city_hall_logo_alternative_text")
  end
end
