require "net/smtp"

module Decidim
  module Bulletin
    module Admin
      # Service to test connections to email servers before saving
      class EmailServerConnectionTester
        # Initializes the email server connection tester
        #
        # @param [Hash] settings The email server settings to test
        def initialize(settings)
          @settings = settings
          @logger = Rails.logger
        end

        # Tests the connection to the email server
        #
        # @return [Array<Boolean, String>] Returns [true, nil] if connection succeeds
        #                                 or [false, error_message] if it fails
        def test_connection
          begin
            # Configure the mail settings for testing
            mail_settings = { address: @settings[:server], port: @settings[:port] }
            
            # Add domain if present
            mail_settings[:domain] = @settings[:domain] if @settings[:domain].present?
            
            # Handle STARTTLS
            mail_settings[:enable_starttls_auto] = @settings[:use_start_tls] if @settings[:use_start_tls].present?
            
            # Only add authentication settings if it's not "none"
            if @settings[:authentication].present? && @settings[:authentication] != "none"
              auth_type = @settings[:authentication].to_sym
              mail_settings[:authentication] = auth_type
              
              # Only add credentials if we're using authentication
              if @settings[:username].present?
                mail_settings[:user_name] = @settings[:username]
              end
              
              if @settings[:password].present?
                mail_settings[:password] = @settings[:password]
              end
            end
            
            # Log the connection attempt (without password)
            log_settings = mail_settings.except(:password)
            @logger.info("Testing email server connection with settings: #{log_settings.inspect}")
            
            # Create a temporary mail client
            smtp = Net::SMTP.new(mail_settings[:address], mail_settings[:port])
            smtp.enable_starttls_auto if mail_settings[:enable_starttls_auto] && smtp.respond_to?(:enable_starttls_auto)
            
            # Choose the appropriate connection method based on whether we have auth
            if mail_settings[:authentication]
              # Connect with authentication
              smtp.start(
                mail_settings[:domain] || 'localhost',
                mail_settings[:user_name],
                mail_settings[:password],
                mail_settings[:authentication]
              ) do |smtp_connection|
                # Successfully connected if we reach here
              end
            else
              # Connect without authentication
              smtp.start(mail_settings[:domain] || 'localhost') do |smtp_connection|
                # Successfully connected if we reach here
              end
            end
            
            [true, nil]
          rescue Net::SMTPAuthenticationError => e
            @logger.error("SMTP Authentication Error: #{e.message}")
            [false, "Authentication failed. Please check your username and password."]
          rescue Net::SMTPServerBusy => e
            @logger.error("SMTP Server Busy: #{e.message}")
            [false, "The mail server is currently busy. Please try again later."]
          rescue Net::SMTPSyntaxError => e
            @logger.error("SMTP Syntax Error: #{e.message}")
            [false, "There was a syntax error in the command sent to the mail server."]
          rescue Net::SMTPFatalError => e
            @logger.error("SMTP Fatal Error: #{e.message}")
            [false, "A fatal error occurred: #{e.message}"]
          rescue Net::SMTPUnknownError => e
            @logger.error("SMTP Unknown Error: #{e.message}")
            [false, "An unknown error occurred while connecting to the mail server: #{e.message}"]
          rescue Net::OpenTimeout, Net::ReadTimeout => e
            @logger.error("SMTP Timeout Error: #{e.message}")
            [false, "Connection timed out. Please check that the server address and port are correct."]
          rescue SocketError => e
            @logger.error("Socket Error: #{e.message}")
            [false, "Could not connect to the mail server. Please check the server address."]
          rescue => e
            @logger.error("Unhandled SMTP Error (#{e.class.name}): #{e.message}")
            # Check for common error patterns and provide helpful messages
            error_message = e.message.to_s.downcase
            
            if error_message.include?("wrong authentication type none") || error_message.include?("wrong authentication type")
              @logger.info("Handling wrong authentication type error")
              # This server requires authentication but we tried to connect without it or with wrong type
              [false, "This server requires authentication. Try changing the authentication type to 'plain', 'login', or 'cram_md5' instead of 'none'."]
            elsif error_message.include?("530 5.7.0") || error_message.include?("authentication required") || 
                  error_message.include?("auth") || error_message.include?("5.7.8")
              [false, "This server requires authentication. Please provide username and password and select the appropriate authentication type."]
            elsif error_message.include?("certificate verify failed")
              [false, "SSL certificate verification failed. You may need to enable or disable STARTTLS."]
            else
              [false, "Connection error: #{e.message}"]
            end
          end
        end
      end
    end
  end
end
