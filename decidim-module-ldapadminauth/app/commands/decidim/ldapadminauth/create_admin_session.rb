require "rectify"

module Decidim
  module Ldapadminauth
    class CreateAdminSession < ::Rectify::Command
      # Constructor
      def initialize(form)
        @form = form
      end

      # Call command
      def call
        return broadcast(:invalid) if @form.invalid?

        auth_result = authenticate_user_with_ad?
        return broadcast(:unavailable) if auth_result.nil?
        return broadcast(:invalid) unless auth_result
        return broadcast(:blocked) if @user.blocked?

        broadcast(:ok, @user)
      end

      # Try to authenticate with AD and create user in local db when user do not exist.
      # Returns false on invalid credentials, nil on LDAP unavailability.
      def authenticate_user_with_ad?
        # return @user = Decidim::User.find_by(nickname: @form.login)
        ad_auth_service = Decidim::Ldapadminauth::AdAuthorizationService.new(@form.login, @form.password)
        @user = ad_auth_service.call
        @user ? true : false
      rescue Decidim::Ldapadminauth::LdapLoadBalancer::AllHostsFailedError => e
        Rails.logger.error("[CreateAdminSession] LDAP authentication unavailable: #{e.message}")
        nil
      end
    end
  end
end  