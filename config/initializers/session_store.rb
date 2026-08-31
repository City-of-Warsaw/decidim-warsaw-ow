# frozen_string_literal: true

# Configure Redis as session store for multi-pod deployment
# This ensures session data is shared across all application instances

# Build Redis URL with database 2 for sessions (database 0 = Sidekiq, database 1 = Action Cable)
redis_base_url = ENV['REDIS_URL'].present? ? ENV['REDIS_URL'] : 'redis://localhost:6379'

# Insert password into URL if REDIS_PASSWORD is set and URL doesn't already contain credentials
redis_url_with_auth = if ENV['REDIS_PASSWORD'].present? && !redis_base_url.include?('@')
                        # Insert :password@ after redis://
                        redis_base_url.sub('redis://', "redis://:#{ENV['REDIS_PASSWORD']}@")
                      else
                        redis_base_url
                      end

# Append /2 for database selection if not already specified
redis_session_url = if redis_url_with_auth.match?(%r{/\d+$})
                      redis_url_with_auth
                    else
                      "#{redis_url_with_auth.chomp('/')}/2"
                    end

redis_config = {
  url: redis_session_url,
  reconnect_attempts: 3,
  reconnect_delay: 0.5,
  reconnect_delay_max: 5.0
}

Rails.application.config.session_store :redis_session_store,
                                       redis: redis_config,
                                       expire_after: 3.hours,
                                       key: '_decidim_warsaw_session',
                                       threadsafe: true,
                                       secure: Rails.env.production?,
                                       same_site: :lax,
                                       httponly: true,
                                       serializer: :hybrid,
                                       on_redis_down: lambda { |e, _env, _sid|
                                         Rails.logger.error("Redis session store error: #{e.class}: #{e.message}")
                                       }
