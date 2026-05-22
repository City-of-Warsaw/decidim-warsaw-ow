# frozen_string_literal: true

redis_url = ENV.fetch('REDIS_URL', 'redis://localhost:6379')
redis_password = ENV['REDIS_PASSWORD']

Sidekiq.configure_server do |config|
  config.redis = {
    url: redis_url,
    password: redis_password,
    # Connection pool size = concurrency (5) + 5 buffer = 10 per pod
    # For 3 pods = 30 connections max to Redis
    size: ENV.fetch('SIDEKIQ_REDIS_POOL_SIZE', 10).to_i
  }
end

Sidekiq.configure_client do |config|
  config.redis = {
    url: redis_url,
    password: redis_password,
    # Client pool for Rails processes (Puma workers)
    size: ENV.fetch('SIDEKIQ_CLIENT_POOL_SIZE', 5).to_i
  }
end
