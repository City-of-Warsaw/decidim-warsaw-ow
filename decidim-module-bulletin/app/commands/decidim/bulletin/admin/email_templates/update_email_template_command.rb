# frozen_string_literal: true

module Decidim
  module Bulletin
    module Admin
      module EmailTemplates
        # A command with all the business logic to update an email template
        class UpdateEmailTemplateCommand < BaseEmailTemplateCommand
          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid and the email template was updated.
          # - :invalid if the form wasn't valid and we couldn't proceed.
          # - :not_found if the email template could not be found.
          #
          # Returns nothing.
          def call
            return broadcast(:invalid) if form.invalid?
            return broadcast(:not_found) unless template

            Decidim.traceability.perform_action!(:update, template, form.current_user) do
              update_template!
            end
            broadcast(:ok)
          rescue ActiveRecord::RecordInvalid => e
            form.errors.add(:base, e.message)
            broadcast(:invalid)
          end

          private

          def update_template!
            template.update!(template_attributes)
          end
        end
      end
    end
  end
end
