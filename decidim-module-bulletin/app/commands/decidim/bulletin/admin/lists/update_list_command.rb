# frozen_string_literal: true

module Decidim
  module Bulletin
    module Admin
      module Lists
        # A command with all the business logic to update a bulletin list
        class UpdateListCommand < BaseListCommand
          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid and the list was updated.
          # - :invalid if the form wasn't valid and we couldn't proceed.
          # - :not_found if the list could not be found.
          #
          # Returns nothing.
          def call
            return broadcast(:invalid) if form.invalid?
            return broadcast(:not_found) unless list

            Decidim.traceability.perform_action!(:update, list, form.current_user) do
              update_list!
            end
            broadcast(:ok)
          rescue ActiveRecord::RecordInvalid => e
            form.errors.add(:base, e.message)
            broadcast(:invalid)
          end

          private

          def update_list!
            list.update!(list_attributes)
          end
        end
      end
    end
  end
end
