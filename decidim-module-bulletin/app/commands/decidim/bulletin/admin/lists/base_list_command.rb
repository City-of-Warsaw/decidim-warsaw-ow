# frozen_string_literal: true

module Decidim
  module Bulletin
    module Admin
      module Lists
        # Base command with common functionality for bulletin list operations
        class BaseListCommand < Decidim::Command
          # Public: Initializes the command.
          #
          # form     - A form object with the params.
          # list     - The bulletin list to update (optional)
          def initialize(form, list = nil)
            @form = form
            @list = list
          end

          protected

          attr_reader :form, :list

          def list_attributes
            attrs = {
              name: form.name,
              description: form.description,
              is_system: form.is_system,
              email_server_id: form.email_server_id,
              visible_to_roles: form.visible_to_roles
            }
            
            if current_organization
              attrs[:organization] = current_organization
            end
            
            attrs
          end
          
          def current_organization
            form.current_organization if form.respond_to?(:current_organization)
          end
        end
      end
    end
  end
end
