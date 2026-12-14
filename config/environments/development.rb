# frozen_string_literal: true

require "active_support/core_ext/integer/time"

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Local fallback so development can encrypt without a secret store.
  # Production and UAT must set the three ACTIVE_RECORD_ENCRYPTION_* variables.
  if ENV["ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY"].blank?
    config.active_record.encryption.primary_key = "local-dev-primary-key-ow-0001"
    config.active_record.encryption.deterministic_key = "local-dev-deterministic-key-ow-0001"
    config.active_record.encryption.key_derivation_salt = "local-dev-key-derivation-salt-ow-0001"
  end

  config.x.blind_index_key = "local-dev-blind-index-key-ow-0001" if ENV["BLIND_INDEX_KEY"].blank?

  # In the development environment your application's code is reloaded any time
  # it changes. This slows down response time but is perfect for development
  # since you don't have to restart the web server when you make code changes.
  config.cache_classes = false

  # Do not eager load code on boot.
  config.eager_load = false

  # Show full error reports.
  config.consider_all_requests_local = true

  # Enable server timing
  config.server_timing = true

  # Enable/disable caching. By default caching is disabled.
  # Run rails dev:cache to toggle caching.
  if Rails.root.join("tmp/caching-dev.txt").exist?
    config.action_controller.perform_caching = true
    config.action_controller.enable_fragment_cache_logging = true

    config.cache_store = :memory_store
    config.public_file_server.headers = {
      "Cache-Control" => "public, max-age=#{2.days.to_i}"
    }
  else
    config.action_controller.perform_caching = false

    config.cache_store = :null_store
  end

  # Store uploaded files on the local file system (see config/storage.yml for options).
  config.active_storage.service = :local

  # Use a real queuing backend for Active Job (and separate queues per environment).
  config.active_job.queue_adapter = :sidekiq
  # config.active_job.queue_name_prefix = "decidim_warsaw_ow_production"

  # Don't care if the mailer can't send.
  config.action_mailer.raise_delivery_errors = true
  config.action_mailer.default_url_options = { port: 3000, host: "localhost" }
  config.action_mailer.smtp_settings = {
    :address => ENV.fetch('SMTP_HOST', 'localhost'),
    :port => ENV.fetch('SMTP_PORT', '1025'),
    :authentication => :plain,
    :user_name => ENV.fetch('SMTP_USERNAME', 'sender'),
    :password => ENV['SMTP_PASSWORD'],
    :domain => ENV.fetch('SMTP_DOMAIN', 'localhost'),
    :enable_starttls_auto => false,
    :openssl_verify_mode => "none"
  }

  config.action_mailer.perform_caching = false

  # Print deprecation notices to the Rails logger.
  config.active_support.deprecation = :log

  # Raise exceptions for disallowed deprecations.
  config.active_support.disallowed_deprecation = :raise

  # Tell Active Support which deprecation messages to disallow.
  config.active_support.disallowed_deprecation_warnings = []

  # Raise an error on page load if there are pending migrations.
  config.active_record.migration_error = :page_load

  # Highlight code that triggered database queries in logs.
  config.active_record.verbose_query_logs = true

  # Suppress logger output for asset requests.

  # Raises error for missing translations.
  # config.i18n.raise_on_missing_translations = true

  # Annotate rendered view with file names.
  # config.action_view.annotate_rendered_view_with_filenames = true

  # Uncomment if you wish to allow Action Cable access from any origin.
  # config.action_cable.disable_request_forgery_protection = true

  # Performance configs for local testing
  if ENV.fetch("RAILS_BOOST_PERFORMANCE", false).to_s == "true"
    # Indicate boost performance mode
    config.boost_performance = true
    # Enable caching and eager load
    config.eager_load = true
    config.cache_classes = true
    # Logging
    config.log_level = :info
    config.action_view.logger = nil
    # Compress the HTML responses with gzip
    config.middleware.use Rack::Deflater
  end

  # Allow hosts from an environment variable, or default to an empty array if not set.
  config.hosts += ENV.fetch("ALLOWED_HOSTS", "").split(",") if ENV["ALLOWED_HOSTS"].present?

  # Set database environment variables for Sidekiq workers
  ENV["DATABASE_HOST"] ||= "localhost"
  ENV["DATABASE_PORT"] ||= "5432"
  ENV["DATABASE_USERNAME"] ||= "postgres"
  ENV["DATABASE_PASSWORD"] ||= ""
end
