# frozen_string_literal: true

module Decidim
  module Bulletin
    module Admin
      module EmailTemplates
        # A command with all the business logic to create a new email template
        class CreateEmailTemplateCommand < BaseEmailTemplateCommand
          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid and the email template was created.
          # - :invalid if the form wasn't valid and we couldn't proceed.
          #
          # Returns nothing.
          def call
            return broadcast(:invalid) if form.invalid?

            Decidim.traceability.perform_action!(:create, Decidim::Bulletin::EmailTemplate, form.current_user) do
              create_template!
            end
            broadcast(:ok)
          rescue ActiveRecord::RecordInvalid => e
            form.errors.add(:base, e.message)
            broadcast(:invalid)
          end

          private

          def create_template!
            Decidim::Bulletin::EmailTemplate.create!(template_attributes)
          end
        end
      end
    end
  end
end
