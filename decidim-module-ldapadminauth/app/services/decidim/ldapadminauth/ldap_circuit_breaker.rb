module Decidim
  module Ldapadminauth
    # Circuit breaker for LDAP host availability tracking using Redis.
    #
    # Each host has two Redis keys:
    #   ldap:cb:failures:{host} - consecutive failure counter (expires automatically)
    #   ldap:cb:open:{host}     - circuit open marker with TTL equal to recovery timeout
    #
    # When failure count reaches the threshold, the circuit opens and the host
    # is excluded from the pool for RECOVERY_TIMEOUT seconds. After TTL expiry
    # the key disappears and the host re-enters the pool automatically.
    class LdapCircuitBreaker
      FAILURE_THRESHOLD = Integer(ENV.fetch("AD_CB_FAILURE_THRESHOLD", 2)) 
      RECOVERY_TIMEOUT = Integer(ENV.fetch("AD_CB_RECOVERY_TIMEOUT", 300)) # seconds

      FAILURES_KEY_PREFIX = "ldap:cb:failures:"
      OPEN_KEY_PREFIX = "ldap:cb:open:"

      def initialize(redis)
        @redis = redis
      end

      def available?(host)
        !@redis.exists?(open_key(host))
      end

      def record_failure(host)
        failures = @redis.incr(failures_key(host))
        # Keep the failure counter alive slightly longer than the recovery window
        @redis.expire(failures_key(host), RECOVERY_TIMEOUT * 2)

        return unless failures >= FAILURE_THRESHOLD

        @redis.set(open_key(host), 1, ex: RECOVERY_TIMEOUT)
        Rails.logger.warn(
          "[LdapCircuitBreaker] Circuit opened for #{host} after #{failures} failures. " \
            "Will retry in #{RECOVERY_TIMEOUT}s."
        )
      end

      def record_success(host)
        @redis.del(failures_key(host), open_key(host))
      end

      private

      def failures_key(host)
        "#{FAILURES_KEY_PREFIX}#{host}"
      end

      def open_key(host)
        "#{OPEN_KEY_PREFIX}#{host}"
      end
    end
  end
end
