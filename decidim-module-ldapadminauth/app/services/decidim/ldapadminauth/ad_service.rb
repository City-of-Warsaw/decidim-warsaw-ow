module Decidim
  module Ldapadminauth
    class AdService
      def initialize
        hosts = parse_hosts(ENV['AD_HOSTS'], ENV['AD_HOST'])
        @load_balancer = LdapLoadBalancer.new(hosts, circuit_breaker: build_circuit_breaker)
        @ldap_tls = ENV['AD_USE_TLS'] || "false"
        @ldap_port = ENV['AD_PORT']
        @ldap_user = ENV['AD_USER']
        @ldap_password = ENV['AD_PASSWORD']
        @ldap_debug = ENV["AD_DEBUG"]
        @base_dn = ENV['AD_BASE_DN']

        @attr_login = ENV['AD_ATTR_LOGIN'] || "uid"
        @attr_firstname = ENV['AD_ATTR_FIRSTNAME']
        @attr_lastname = ENV['AD_ATTR_LASTNAME']
        @attr_mail = ENV['AD_ATTR_MAIL']
        @attr_groups = ENV['AD_ATTR_GROUP'] || ""
      end

      attr_reader :user_attrs

      def authenticate(login, password)
        if login && password
          @user_attrs = attrs = get_user_info(login)
          @load_balancer.with_failover { |host| initialize_ldap_con(attrs.dn, password, host).bind } if @user_attrs&.dn
        end
      end

      def get_ad_user(login)
        user_attrs = get_user_info(login)
        if @ldap_debug == "true"
          puts "DEBUG: LDAP User Attributes: #{user_attrs}"
        end
        return unless user_attrs.try(@attr_mail) && user_attrs.try(@attr_login)
        groups = []
        if @attr != ""
          groups = user_attrs.try(@attr_groups)
        end
        AdUser.new(
          user_attrs.dn,
          user_attrs.try(@attr_login).first,
          user_attrs.try(@attr_firstname).first,
          user_attrs.try(@attr_lastname).first,
          user_attrs.try(@attr_mail).first,
          groups,
        ) if user_attrs
      end

      def initialize_ldap_con(ldap_user = @ldap_user, ldap_password = @ldap_password, host = nil)
        options = {
          host: host,
          port: @ldap_port,
          connect_timeout: 3,
          auth: {
            method: :simple,
            username: ldap_user,
            password: ldap_password
          }
        }
        if @ldap_tls == "true"
          options[:encryption] = {
            method: :simple_tls,
            tls_options: {
              verify_mode: OpenSSL::SSL::VERIFY_PEER
            }
          }
        end
        if @ldap_debug == "true"
          puts "DEBUG: CONNECTING TO LDAP WITH OPTIONS: #{options.merge(auth: { method: :simple, username: ldap_user, password: '[FILTERED]' })}"
        end
        Net::LDAP.new options
      end

      def get_user_info(login)
        search_filter = Net::LDAP::Filter.eq(@attr_login, login)

        if @ldap_debug == "true"
          puts "DEBUG: Searching for user: #{login} with attribute: #{@attr_login}"
          puts "DEBUG: Filter: #{search_filter}"
          puts "DEBUG: BASE: #{@base_dn}"
        end

        @load_balancer.with_failover do |host|
          ldap_con = initialize_ldap_con(@ldap_user, @ldap_password, host)
          attrs = nil

          ldap_con.search(base: @base_dn, filter: search_filter) do |entry|
            if @ldap_debug == "true"
              result = "DN: #{entry.dn},"
              entry.each do |attribute, values|
                values.each do |value|
                  if value.encoding == Encoding::ASCII_8BIT
                    result += "#{attribute}: [BINARY DATA - #{value.bytesize} bytes],"
                  else
                    safe_value = value.to_s.encode('UTF-8', invalid: :replace, undef: :replace)
                    result += "#{attribute}: #{safe_value},"
                  end
                end
              end
              puts "DEBUG: Found entry: #{result}"
            end
            attrs = entry
          end

          attrs
        end
      end

      def bind_as(dn, password)
        @load_balancer.with_failover do |host|
          initialize_ldap_con(dn, password, host).bind
        end
      end

      private

      def build_circuit_breaker
        redis_url = ENV["REDIS_URL"].presence || "redis://localhost:6379"
        redis_password = ENV["REDIS_PASSWORD"].presence
        redis_config = { url: redis_url }
        redis_config[:password] = redis_password if redis_password
        LdapCircuitBreaker.new(Redis.new(**redis_config))
      rescue Redis::BaseError => e
        Rails.logger.warn("[AdService] Redis unavailable, circuit breaker disabled: #{e.message}")
        nil
      end

      def parse_hosts(ad_hosts_env, ad_host_env)
        if ad_hosts_env.present?
          ad_hosts_env.split(",").map(&:strip).reject(&:empty?)
        elsif ad_host_env.present?
          [ad_host_env]
        else
          raise ArgumentError, "Neither AD_HOSTS nor AD_HOST is configured"
        end
      end

    end
  end
end