module Decidim
  module Bulletin
    module Admin
      class EmailServersForm < Decidim::Form
        attribute :id, Integer
        attribute :edit_mode, Boolean
        attribute :name, String
        attribute :server, String
        attribute :current_organization, Decidim::Organization
        attribute :port, Integer
        attribute :domain, String
        attribute :authentication, String
        attribute :username, String
        attribute :password, String
        attribute :use_start_tls, Boolean
        attribute :from_name, String
        attribute :from_email, String
        attribute :reply_to_email, String
        attribute :test_connection, Boolean, default: true

        validates :name, presence: true
        validates :server, presence: true
        validates :port, presence: true
        validates :from_name, presence: true
        validates :from_email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
        validates :reply_to_email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
        validates :password, presence: true, if: :password_required_for_new_record?

        # Allow validation to be skipped by setting test_connection to false
        # This is useful for imports or bulk operations
        attribute :skip_connection_validation, Boolean, default: false

        def map_model(model)
          self.id = model.id
          self.name = model.name
          self.server = model.server
          self.port = model.port
          self.username = model.username
          # Don't map password for security - it should be entered fresh
          self.domain = model.domain
          self.authentication = model.authentication
          self.use_start_tls = model.use_start_tls
          self.from_name = model.from_name
          self.from_email = model.from_email
          self.reply_to_email = model.reply_to_email
          self.edit_mode = model.id > 0
        end

        def authentication_types
          { none: "none", cram_md5: "cram_md5", plain: "plain", login: "login" }
        end

        # Only validate password if it's being changed (not empty)
        def password_required?
          password.present?
        end

        # Check if password is required for new record
        def password_required_for_new_record?
          edit_mode == false
        end

        # Validate the email server connection if requested
        # @return [Boolean] true if connection is valid or testing is skipped, false otherwise
        def validate_connection
          return true if skip_connection_validation || !test_connection

          # Get the current password from the database if editing and no password provided
          current_password = if password.blank? && id.present?
                               email_server = Decidim::Bulletin::EmailServer.find_by(id:)
                               email_server&.password
                             else
                               password
                            end

          # Test the connection
          tester = Decidim::Bulletin::Admin::EmailServerConnectionTester.new(
            server:,
            port:,
            domain:,
            username:,
            password: current_password,
            authentication:,
            use_start_tls:
          )

          success, error_message = tester.test_connection
          errors.add(:base, I18n.t("decidim.admin.bulletin.email_servers.form.errors.connection_error", error: error_message)) unless success

          success
        end
      end
    end
  end
end
