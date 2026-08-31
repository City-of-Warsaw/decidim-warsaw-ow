# frozen_string_literal: true

module Decidim
  module Samladminauth
    # Service that processes SAML assertion and upserts the Decidim user.
    # Mirrors the logic from AdAuthorizationService but uses SAML attributes
    # instead of LDAP.
    class SamlAuthorizationService
      def initialize(saml_response)
        @saml_response = saml_response
        @attributes = saml_response.attributes
      end

      def call
        log_saml_claims
        return nil unless authorized?

        ActiveRecord::Base.transaction do
          find_or_create_user
          update_user
        end

        @user
      rescue StandardError => e
        Rails.logger.error("SAML Authorization error: #{e.message}")
        Rails.logger.error(e.backtrace.join("\n"))
        nil
      end

      private

      def email
        @email ||= begin
          email_value = @saml_response.nameid ||
                        @attributes["http://schemas.xmlsoap.org/ws/2005/05/identity/claims/emailaddress"] ||
                        @attributes["emailaddress"] ||
                        @attributes["email"]
          email_value&.downcase
        end
      end

      def first_name
        @first_name ||= begin
          @attributes["http://schemas.xmlsoap.org/ws/2005/05/identity/claims/givenname"] ||
            @attributes["givenname"] ||
            @attributes["firstName"] || ""
        end
      end

      def last_name
        @last_name ||= begin
          @attributes["http://schemas.xmlsoap.org/ws/2005/05/identity/claims/surname"] ||
            @attributes["surname"] ||
            @attributes["lastName"] || ""
        end
      end

      def full_name
        "#{first_name} #{last_name}".strip.presence || email&.split("@")&.first || "Admin User"
      end

      def nickname
        @nickname ||= begin
          base = email&.split("@")&.first || "admin_#{SecureRandom.hex(4)}"
          base.gsub(".", "_").gsub("-", "_")
        end
      end

      def groups
        @groups ||= begin
          group_attr = @attributes["http://schemas.microsoft.com/ws/2008/06/identity/claims/groups"] ||
                       @attributes["groups"] || []
          Array(group_attr)
        end
      end

      def log_saml_claims
        return unless ENV["SAML_DEBUG"] == "true"

        Rails.logger.debug("SAML login attempt — nameid: #{@saml_response.nameid.inspect}")
        Rails.logger.debug("SAML claims received: #{@attributes.to_h.keys.inspect}")
        Rails.logger.debug("SAML resolved — email: #{email.inspect}, first_name: #{first_name.inspect}, last_name: #{last_name.inspect}, groups: #{groups.inspect}")
      end

      def authorized?
        return false if email.blank?

        required_group = ENV.fetch("SAML_REQUIRED_GROUP", "")
        return true if required_group.blank?

        groups.include?(required_group)
      end

      def organization
        @organization ||= Decidim::Organization.first
      end

      def find_or_create_user
        @user = Decidim::User.find_by(nickname: nickname, decidim_organization_id: organization.id)
        @user ||= Decidim::User.find_by(email: email, decidim_organization_id: organization.id)
        @user ||= create_user
      end

      def create_user
        password = SecureRandom.hex(32)
        Decidim::User.create!(
          email: email,
          name: full_name,
          nickname: Decidim::UserBaseEntity.nicknamize(nickname, organization: organization),
          password: password,
          password_confirmation: password,
          organization: organization,
          confirmed_at: Time.current,
          locale: "pl",
          tos_agreement: true,
          admin: true
        )
      end

      def update_user
        @user.update_columns(
          admin: true,
          email: email,
          name: full_name,
          confirmed_at: Time.current,
          confirmation_token: nil,
          confirmation_sent_at: nil,
          unconfirmed_email: nil
        )

        update_additional_data if defined?(Decidim::Volunteering::Accounts::UserAdditionalData)
      end

      def update_additional_data
        additional = Decidim::Volunteering::Accounts::UserAdditionalData
                       .find_or_initialize_by(decidim_user_id: @user.id)
        additional.user = @user
        additional.organization = organization
        additional.first_name = first_name
        additional.last_name = last_name
        additional.save(validate: false)
      end
    end
  end
end
