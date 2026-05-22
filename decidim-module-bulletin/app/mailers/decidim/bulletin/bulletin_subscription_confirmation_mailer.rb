module Decidim::Bulletin
  class BulletinSubscriptionConfirmationMailer < Decidim::ApplicationMailer
    include Decidim::TranslationsHelper
    include Decidim::ApplicationHelper

    helper Decidim::ResourceHelper
    helper Decidim::TranslationsHelper
    helper Decidim::ApplicationHelper

    def send_subscription_confirmation_email(email_server, email_to, confirmation_url)
      @confirmation_url = confirmation_url
      # Start with basic delivery options
      delivery_options = {
        address: email_server.server.strip, # Remove any whitespace
        port: email_server.port,
        domain: email_server.domain&.strip || "localhost",
        enable_starttls_auto: email_server.use_start_tls || false,
        openssl_verify_mode: "none"
      }

      # Only add authentication settings if authentication type is not "none"
      if email_server.authentication.present? && email_server.authentication.to_s != "none"
        delivery_options[:authentication] = email_server.authentication.to_sym
        delivery_options[:user_name] = email_server.username.strip if email_server.username.present?
        delivery_options[:password] = email_server.password if email_server.password.present?
      end

      # Set up mail options
      options = {
        to: email_to,
        from: "#{email_server.from_name} <#{email_server.from_email}>",
        subject: I18n.t("decidim.bulletin.mailer.subscription_confirmation.subject"),
        delivery_method_options: delivery_options
      }
      options[:reply_to] = email_server.reply_to_email if email_server.reply_to_email.present?
      # Mark as bulletin mail so the system reply_to interceptor skips it
      headers["X-Bulletin-Mailer"] = "1"

      begin
          @organization = email_server.organization
          mail(options)
          logger.info("Email successfully delivered to #{email_to}")
      rescue StandardError => e
        logger.error("Failed to deliver email: #{e.message}")
        logger.error(e.backtrace.join("\n"))
        raise e
      end
    end
  end
end