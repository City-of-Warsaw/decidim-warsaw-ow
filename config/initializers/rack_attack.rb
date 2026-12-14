# frozen_string_literal: true

# Rate limiting configuration using Rack::Attack
# https://github.com/rack/rack-attack
#
# This protects expensive endpoints (like GUS API calls) from abuse.
# Uses Redis as cache store for distributed rate limiting across multiple pods/servers.
#
# Environment variables:
#   REDIS_URL - Redis connection URL (default: redis://localhost:6379)
#   REDIS_PASSWORD - Redis authentication password (optional)

class Rack::Attack
  ### Configure Cache ###

  redis_url = ENV.fetch('REDIS_URL', 'redis://localhost:6379')
  redis_password = ENV['REDIS_PASSWORD']

  # Build Redis configuration for ActiveSupport::Cache::RedisCacheStore
  redis_config = { url: redis_url }
  redis_config[:password] = redis_password if redis_password.present?
  
  # RedisCacheStore is thread-safe and supports distributed caching
  # Perfect for rate limiting in multi-pod Kubernetes deployments
  Rack::Attack.cache.store = ActiveSupport::Cache::RedisCacheStore.new(**redis_config)

  ### Throttle Configuration ###

  # Throttle GUS API data fetch endpoint
  # 
  # Strategy: Multi-layer protection
  # 1. Per-IP: Prevent single bot from hammering the endpoint
  # 2. Per-session: Allow legitimate users who make typos/corrections
  # 3. Global: Protect against distributed attacks and API quota
  #
  # Assumptions:
  # - Normal user makes 1-3 attempts (typos, corrections)
  # - Registration takes 2-5 minutes to complete
  # - GUS API has monthly quota limits
  # - Bots try rapid automated requests

  # Layer 1: Per IP - Allow corrections but block rapid automation
  # Limit: 10 requests per 2 minutes per IP
  # Reasoning: User can try 10 different REGONs or fix typos multiple times
  #            2 minutes is short enough to catch bots, long enough for humans
  throttle("gus_api/ip", limit: 10, period: 2.minutes) do |req|
    if req.path == "/registration/gus_data/fetch" && req.post?
      req.ip
    end
  end

  # Layer 2: Per session - More generous for legitimate users
  # Limit: 15 requests per 10 minutes per session
  # Reasoning: Single user filling form can try multiple times
  #            10 minutes covers full registration flow with retries
  throttle("gus_api/session", limit: 15, period: 3.minutes) do |req|
    if req.path == "/registration/gus_data/fetch" && req.post?
      req.session[:session_id] if req.session
    end
  end

  # Layer 3: Global burst protection - Prevent concurrent request spikes
  # Limit: 2 requests per second across all users and all pods
  # Reasoning: GUS API documentation mentions 3 req/s limit
  #            With 4 pods, we use 2 req/s as safe buffer to prevent rejections
  #            Handles case when multiple users click simultaneously
  #            Redis ensures this is enforced globally across all pods
  throttle("gus_api/burst", limit: 2, period: 1.second) do |req|
    if req.path == "/registration/gus_data/fetch" && req.post?
      "gus_api_burst"
    end
  end

  # Layer 4: Global hourly quota - GUS API quota enforcement
  # Limit: 4000 requests per hour across all users and all pods
  # Reasoning: GUS API has a hard limit of 6000 requests/hour
  #            We use 4000/hour as safe buffer
  #            This is ~66 requests/minute globally across all pods
  #            Redis-based cache ensures this limit is shared between all pods
  throttle("gus_api/global", limit: 4000, period: 1.hour) do |req|
    if req.path == "/registration/gus_data/fetch" && req.post?
      "gus_api_global"
    end
  end

  def self.api_client_discriminator(req)
    return unless req.path.start_with?("/rest-api/")

    authorization_header = req.env["HTTP_AUTHORIZATION"]
    return unless authorization_header&.start_with?("Bearer")

    authorization_header.split.last
  end

  throttle("rest_api/minute", limit: 60, period: 1.minute) do |req|
    api_client_discriminator(req)
  end

  throttle("rest_api/hour", limit: 1000, period: 1.hour) do |req|
    api_client_discriminator(req)
  end

  throttle("rest_api/day", limit: 10_000, period: 1.day) do |req|
    api_client_discriminator(req)
  end

  ### Custom Response ###

  # Customize the response when rate limit is exceeded
  # rack-attack >= 6.7 passes a Rack::Attack::Request here, not the env hash.
  self.throttled_responder = lambda do |request|
    env = request.env
    match_data = env["rack.attack.match_data"]
    now = Time.now.to_i

    headers = {
      "Content-Type" => "application/json"
    }

    # Add rate limit headers if match_data is available
    if match_data
      retry_after = match_data[:period] - (now % match_data[:period])
      headers["RateLimit-Limit"] = match_data[:limit].to_s
      headers["RateLimit-Remaining"] = "0"
      headers["RateLimit-Reset"] = (now + retry_after).to_s
      headers["Retry-After"] = retry_after.to_s
    end

    # Log rate limit exceeded
    Rails.logger.warn "Rate limit exceeded for #{env['rack.attack.matched']} from IP: #{env['rack.attack.match_discriminator']}"

    error_message = {
      error: "RATE_LIMIT_EXCEEDED"
    }

    [429, headers, [error_message.to_json]]
  end

  ### Logging ###

  # Log all throttle events
  ActiveSupport::Notifications.subscribe("throttle.rack_attack") do |_name, _start, _finish, _request_id, payload|
    req = payload[:request]
    Rails.logger.warn "[Rack::Attack][Throttled] IP: #{req.ip}, Path: #{req.path}, Matched: #{req.env['rack.attack.matched']}"
  end

  ### Safelist/Blocklist (Optional) ###

  # NOTE: Safelist is disabled to allow testing rate limits in development
  # Uncomment if you need to completely bypass Rack::Attack for localhost
  #
  # safelist("allow-localhost") do |req|
  #   Rails.env.development? && req.ip == "127.0.0.1"
  # end

  # Blocklist specific IPs if needed (add to environment variable)
  # blocklist("block-bad-ips") do |req|
  #   ENV["BLOCKED_IPS"]&.split(",")&.include?(req.ip)
  # end
end
