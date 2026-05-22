module Decidim::Bulletin::Admin::EmailServers
  # A command with all the business logic to create a new email server
  class CreateEmailServerCommand < BaseEmailServerCommand
    # Executes the command. Broadcasts these events:
    #
    # - :ok when everything is valid and the email server was created.
    # - :invalid if the form wasn't valid and we couldn't proceed.
    #
    # Returns nothing.
    def call
      return broadcast(:invalid) if form.invalid?

      # Validate the connection if requested
      return broadcast(:connection_error) unless form.validate_connection

      begin
        transaction do
          create_email_server
        end
        broadcast(:ok)
      rescue ActiveRecord::RecordInvalid
        broadcast(:invalid)
      end
    end

    private

    def create_email_server
      @email_server = Decidim::Bulletin::EmailServer.new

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
      Decidim.traceability.perform_action!(:create, @email_server, form.current_user) do
        save_email_server!
      end
    end
  end
end
