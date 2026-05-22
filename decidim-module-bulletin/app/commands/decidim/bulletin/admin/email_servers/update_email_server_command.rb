module Decidim::Bulletin::Admin::EmailServers
  # A command with all the business logic to update an email server
  class UpdateEmailServerCommand < BaseEmailServerCommand
    # Executes the command. Broadcasts these events:
    #
    # - :ok when everything is valid and the email server was updated.
    # - :invalid if the form wasn't valid and we couldn't proceed.
    # - :not_found if the email server could not be found.
    #
    # Returns nothing.
    def call
      return broadcast(:invalid) if form.invalid?
      return broadcast(:not_found) unless email_server

      # Validate the connection if requested
      return broadcast(:connection_error) unless form.validate_connection

      begin
        transaction do
          update_email_server
        end
        broadcast(:ok)
      rescue ActiveRecord::RecordInvalid
        broadcast(:invalid)
      end
    end

    private

    def update_email_server
      attributes = {
        name: form.name,
        server: form.server,
        port: form.port,
        domain: form.domain,
        authentication: form.authentication,
        username: form.username,
        use_start_tls: form.use_start_tls,
        from_name: form.from_name,
        from_email: form.from_email,
        reply_to_email: form.reply_to_email.presence
      }.merge(password_attributes)

      assign_email_server_attributes(attributes)
      Decidim.traceability.perform_action!(:update, email_server, form.current_user) do
        save_email_server!
      end
    end
  end
end
