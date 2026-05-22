# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module TranslatableResourceHelper

      def create_translatable_resource(default_locale_value = "")
        translation = current_organization.available_locales.map { |locale| [locale, ""]}.to_h
        translation[current_organization.default_locale] = default_locale_value
        translation
      end
    end
  end
end
