# frozen_string_literal: true

module Decidim
  module Bulletin
    module Admin
      module Lists
        # A command with all the business logic to create a new bulletin list
        class CreateListCommand < BaseListCommand
          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid and the list was created.
          # - :invalid if the form wasn't valid and we couldn't proceed.
          #
          # Returns nothing.
          def call
            return broadcast(:invalid) if form.invalid?

            Decidim.traceability.perform_action!(:create, Decidim::Bulletin::List, form.current_user) do
              create_list!
            end
            broadcast(:ok)
          rescue ActiveRecord::RecordInvalid => e
            form.errors.add(:base, e.message)
            broadcast(:invalid)
          end

          private

          def create_list!
            Decidim::Bulletin::List.create!(list_attributes)
          end
        end
      end
    end
  end
end
