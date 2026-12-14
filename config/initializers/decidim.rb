# frozen_string_literal: true

Decidim.configure do |config|

  config.maps = {
    provider: :osm,
    api_key: nil,
    dynamic: {
      tile_layer: {
        url: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
        attribution: %(
          <a href="https://www.openstreetmap.org/copyright" target="_blank">&copy; OpenStreetMap</a> contributors
        ).strip
      }
    }
  }
end

# Decidim snapshots DECIDIM_DEFAULT_LOCALE and DECIDIM_AVAILABLE_LOCALES when the
# gem loads, before Figjam reads config/application.yml. Re-read them here, after
# ENV is populated, so a fresh visit defaults to Polish.
Decidim.available_locales = Decidim::Env.new("DECIDIM_AVAILABLE_LOCALES", "pl,en").to_array
Decidim.default_locale = Decidim::Env.new("DECIDIM_DEFAULT_LOCALE", "pl").to_s

Rails.application.config.i18n.available_locales = Decidim.available_locales
Rails.application.config.i18n.default_locale = Decidim.default_locale

raw_admin_password_expiration_days = ENV["DECIDIM_ADMIN_PASSWORD_EXPIRATION_DAYS"]
Decidim.admin_password_expiration_days =
  if raw_admin_password_expiration_days.nil? || raw_admin_password_expiration_days.strip.empty?
    90
  else
    Integer(raw_admin_password_expiration_days)
  end

# Inform Decidim about the assets folder
Decidim.register_assets_path File.expand_path("app/packs", Rails.application.root)
