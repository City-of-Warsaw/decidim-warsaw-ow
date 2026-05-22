Sentry.init do |config|
  config.dsn = Rails.application.secrets.sentry[:dsn]
  config.breadcrumbs_logger = [:active_support_logger, :http_logger]
  config.traces_sample_rate = Rails.application.secrets.sentry[:traces_sample_rate]
  config.profiles_sample_rate = Rails.application.secrets.sentry[:profiles_sample_rate]
end
