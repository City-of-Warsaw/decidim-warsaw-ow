# frozen_string_literal: true

module Decidim
  module Samladminauth
    class SessionsController < ::Decidim::ApplicationController
      skip_before_action :verify_authenticity_token, only: [:create]
      before_action :redirect_if_authenticated, only: [:new]

      # GET /adlogin - shows "Login with Azure AD" button
      def new
        @saml_redirect_url = build_saml_redirect_url
      rescue OneLogin::RubySaml::SettingError
        @saml_redirect_url = nil
      end

      # POST/GET /adlogin/callback - handles SAML response from Azure AD
      def create
        unless params[:SAMLResponse].present?
          flash[:alert] = t("decidim.samladminauth.sessions.create.missing_response")
          redirect_to new_session_path
          return
        end

        saml_response = OneLogin::RubySaml::Response.new(
          params[:SAMLResponse],
          settings: saml_settings,
          allowed_clock_drift: 30
        )

        if saml_response.is_valid?
          user = SamlAuthorizationService.new(saml_response).call

          if user.nil?
            flash[:alert] = t("decidim.samladminauth.sessions.create.unauthorized")
            redirect_to new_session_path
          elsif user.blocked?
            flash[:alert] = t("decidim.samladminauth.sessions.create.blocked")
            redirect_to new_session_path
          else
            sign_in(:user, user)
            flash[:notice] = t("decidim.samladminauth.sessions.create.success")
            redirect_to decidim.root_path
          end
        else
          Rails.logger.error("SAML Response invalid: #{saml_response.errors.join(', ')}")
          flash[:alert] = t("decidim.samladminauth.sessions.create.invalid_response")
          redirect_to new_session_path
        end
      rescue StandardError => e
        Rails.logger.error("SAML authentication error: #{e.message}")
        Rails.logger.error(e.backtrace.join("\n"))
        flash[:alert] = t("decidim.samladminauth.sessions.create.error")
        redirect_to new_session_path
      end

      # GET /adlogin/metadata - SP metadata for Azure AD configuration
      def metadata
        meta = OneLogin::RubySaml::Metadata.new
        render xml: meta.generate(saml_settings), content_type: "application/xml"
      end

      private

      def redirect_if_authenticated
        redirect_to decidim.root_path if current_user
      end

      def build_saml_redirect_url
        request_obj = OneLogin::RubySaml::Authrequest.new
        request_obj.create(saml_settings)
      end

      def saml_settings
        settings = OneLogin::RubySaml::Settings.new

        # SP (Service Provider) configuration
        base_url = ENV.fetch("SAML_BASE_URL", request.base_url)
        settings.assertion_consumer_service_url = "#{base_url}/adlogin/callback"
        settings.sp_entity_id = "#{base_url}/adlogin/metadata"
        settings.name_identifier_format = "urn:oasis:names:tc:SAML:1.1:nameid-format:emailAddress"

        # IdP (Identity Provider / Azure AD) configuration
        settings.idp_entity_id = ENV.fetch("SAML_IDP_ENTITY_ID", "")
        settings.idp_sso_service_url = ENV.fetch("SAML_IDP_SSO_URL", "")
        settings.idp_slo_service_url = ENV.fetch("SAML_IDP_SLO_URL", "")
        settings.idp_cert = idp_cert

        # Security settings
        settings.security[:authn_requests_signed] = false
        settings.security[:want_assertions_signed] = true
        settings.security[:want_assertions_encrypted] = false
        settings.security[:digest_method] = XMLSecurity::Document::SHA256
        settings.security[:signature_method] = XMLSecurity::Document::RSA_SHA256

        settings
      end

      # Azure AD signing certificate. A mounted file takes priority over the
      # SAML_IDP_CERT env var, since the env var has to escape newlines as
      # literal "\n" sequences, which is a common source of a malformed PEM.
      def idp_cert
        cert_path = Rails.root.join("config", "certs", "azure_ad_saml.crt")
        source, raw_cert =
          if cert_path.exist?
            ["file #{cert_path}", File.read(cert_path)]
          elsif ENV["SAML_IDP_CERT"].present?
            ["SAML_IDP_CERT env var", ENV["SAML_IDP_CERT"]]
          end
        return if raw_cert.blank?

        normalized = normalize_pem(raw_cert)
        validate_idp_cert!(normalized, source)
        normalized
      end

      # Accepts the certificate whether it already contains real newlines
      # (file, some ConfigMap mounts) or literal "\n" sequences (env vars,
      # which cannot hold actual newlines), and strips stray wrapping quotes.
      def normalize_pem(raw_cert)
        cert = raw_cert.strip.delete_prefix('"').delete_suffix('"')
        cert.include?("\n") ? cert : cert.gsub('\n', "\n")
      end

      # Fails fast with a diagnosable log message instead of letting a
      # malformed certificate surface as a cryptic OpenSSL ASN1 error deep
      # inside ruby-saml. The certificate content itself is not secret (it is
      # the public IdP signing cert, also visible in every SAML response).
      def validate_idp_cert!(cert, source)
        OpenSSL::X509::Certificate.new(cert)
      rescue OpenSSL::X509::CertificateError => e
        Rails.logger.error(
          "SAML IdP certificate from #{source} is not a valid PEM certificate (#{e.message}). " \
          "Length: #{cert.bytesize} bytes, starts with #{cert[0, 40].inspect}, ends with #{cert[-40, 40].inspect}"
        )
        raise
      end
    end
  end
end
