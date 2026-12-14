# frozen_string_literal: true

require_relative "boot"

require "decidim/rails"
require "rack/attack"

# Add the frameworks used by your app that are not loaded by Decidim.
# require "action_mailbox/engine"
# require "action_text/engine"
require "action_cable/engine"
require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module DecidimWarsawOw
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Enable Rack::Attack middleware for rate limiting
    config.middleware.use Rack::Attack

    # English falls back to Polish so unfinished English copy still shows Polish text.
    # Polish falls back to English so new Decidim strings render before they are translated.
    config.i18n.fallbacks = { en: [:pl], pl: [:en] }

    # Identity documents stay readable while older rows are still plaintext.
    # Keep both flags until profile-name backfill has been checked on production.
    # A later deploy turns them off. Turning them off earlier hides every column that is still plaintext.
    config.active_record.encryption.primary_key = ENV["ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY"]
    config.active_record.encryption.deterministic_key = ENV["ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY"]
    config.active_record.encryption.key_derivation_salt = ENV["ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT"]
    require_relative "../lib/decidim/admin_dashboard_routes"
    require_relative "../lib/decidim/public_locale_mount"

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
