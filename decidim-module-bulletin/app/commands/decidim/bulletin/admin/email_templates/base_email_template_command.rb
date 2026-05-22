# frozen_string_literal: true

module Decidim
  module Bulletin
    module Admin
      module EmailTemplates
        # Base command with common functionality for email template operations
        class BaseEmailTemplateCommand < Decidim::Command
          # Public: Initializes the command.
          #
          # form     - A form object with the params.
          # template - The email template to update (optional)
          def initialize(form, template = nil)
            @form = form
            @template = template
          end

          protected

          attr_reader :form, :template

          def find_template
            Decidim::Bulletin::EmailTemplate.find_by(id: form.id)
          end

          def template_attributes
            attrs = {
              name: form.name,
              html_content: form.html_content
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
