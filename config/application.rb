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
    config.load_defaults 6.1

    # Enable Rack::Attack middleware for rate limiting
    config.middleware.use Rack::Attack

    # Fall back to Polish content when a translation is not available in the requested locale.
    # This ensures all content is visible in the English version even without an English translation.
    config.i18n.fallbacks = { en: [:pl] }

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
