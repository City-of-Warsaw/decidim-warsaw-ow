module Decidim::Bulletin::Admin::EmailServers
  # Base command with common functionality for email server operations
  class BaseEmailServerCommand < Decidim::Command
    # Public: Initializes the command.
    #
    # form         - A form object with the params.
    # email_server - The email server to update (optional)
    def initialize(form, email_server = nil)
      @form = form
      @email_server = email_server
    end

    protected

    attr_reader :form, :email_server

    def find_or_build_email_server
      if form.id.present?
        Decidim::Bulletin::EmailServer.find_by(id: form.id) || Decidim::Bulletin::EmailServer.new
      else
        Decidim::Bulletin::EmailServer.new
      end
    end

    def assign_email_server_attributes(attributes)
      attributes[:organization] = current_organization if current_organization
      email_server.assign_attributes(attributes)
    end

    def current_organization
      form.current_organization if form.respond_to?(:current_organization)
    end

    def save_email_server!
      email_server.save!
    end

    def password_attributes
      form.password.present? ? { password: form.password } : {}
    end
  end
end
