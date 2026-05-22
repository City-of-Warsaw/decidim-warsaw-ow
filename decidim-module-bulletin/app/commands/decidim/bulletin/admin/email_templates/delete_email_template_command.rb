# frozen_string_literal: true

module Decidim
  module Bulletin
    module Admin
      module EmailTemplates
        # A command with all the business logic to delete an email template
        class DeleteEmailTemplateCommand < Decidim::Command
          # Public: Initializes the command.
          #
          # template - The email template to delete
          def initialize(template)
            @template = template
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid and the template is deleted.
          # - :invalid if there was an error during deletion.
          #
          # Returns nothing.
          def call
            return broadcast(:invalid) unless template

            Decidim.traceability.perform_action!(:delete, template, current_user) do
              delete_template
            end
            broadcast(:ok)
          rescue StandardError => e
            broadcast(:invalid, e.message)
          end

          private

          attr_reader :template

          def delete_template
            template.destroy!
          end
        end
      end
    end
  end
end
