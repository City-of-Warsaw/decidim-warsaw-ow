module Decidim::Bulletin::Admin::EmailServers
  # A command with all the business logic to delete an email server
  class DeleteEmailServerCommand < Decidim::Command
    # Public: Initializes the command.
    #
    # email_server - The email server to delete
    def initialize(email_server)
      @email_server = email_server
    end

    # Executes the command. Broadcasts these events:
    #
    # - :ok when everything is valid and the email server is deleted.
    # - :invalid if the email server is in use and can't be deleted.
    # - :not_found if the email server could not be found.
    #
    # Returns nothing.
    def call
      return broadcast(:not_found) unless email_server
      return broadcast(:invalid) if email_server_in_use?

      transaction do
        delete_email_server
      end

      broadcast(:ok)
    end

    private

    attr_reader :email_server

    def email_server_in_use?
      Decidim::Bulletin::List.where(email_server_id: email_server.id).any?
    end

    def delete_email_server
      Decidim.traceability.perform_action!(:delete, email_server, current_user) do
        email_server.destroy!
      end
    end
  end
end
