module Decidim
  module Ldapadminauth
    class LdapLoadBalancer
      class AllHostsFailedError < StandardError; end

      def initialize(hosts, circuit_breaker: nil)
        @hosts = hosts
        @circuit_breaker = circuit_breaker
      end

      # Tries each host in random order, skipping hosts with open circuits.
      # Falls back to all hosts if every circuit is open (prevents full outage).
      # Raises AllHostsFailedError if all attempted hosts fail.
      def with_failover
        candidates = available_hosts.shuffle

        candidates.each_with_index do |host, index|
          result = yield(host)
          @circuit_breaker&.record_success(host)
          return result
        rescue Net::LDAP::Error, Errno::ECONNREFUSED, Errno::ETIMEDOUT, SocketError => e
          @circuit_breaker&.record_failure(host)
          Rails.logger.warn("[LdapLoadBalancer] Host #{host} failed (#{e.class}: #{e.message}). " \
                              "Tried #{index + 1}/#{candidates.size} hosts.")
        end

        raise AllHostsFailedError, "All LDAP hosts failed: #{@hosts.join(', ')}"
      end

      private

      def available_hosts
        return @hosts unless @circuit_breaker

        open_hosts, closed_hosts = @hosts.partition { |h| !@circuit_breaker.available?(h) }

        if closed_hosts.empty?
          Rails.logger.warn("[LdapLoadBalancer] All circuits open (#{open_hosts.join(', ')}), retrying all hosts.")
          @hosts
        else
          closed_hosts
        end
      end
    end
  end
end
