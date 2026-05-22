# frozen_string_literal: true

module Decidim
  module Bulletin
    module Admin
      module Lists
        # A command with all the business logic to delete a bulletin list
        class DeleteListCommand < Decidim::Command
          # Public: Initializes the command.
          #
          # list - The bulletin list to delete
          def initialize(list)
            @list = list
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid and the list is deleted.
          # - :invalid if there was an error during deletion.
          # - :cannot_delete_system_list if trying to delete a system list.
          # - :cannot_delete_with_references if trying to delete a list with campaign references.
          #
          # Returns nothing.
          def call
            return broadcast(:invalid) unless list
            return broadcast(:cannot_delete_system_list) if list.is_system

            references_in_campaigns_count = Decidim::Bulletin::Campaign.where(bulletin_list_id: list.id).count
            return broadcast(:cannot_delete_with_references, references_in_campaigns_count) if references_in_campaigns_count.positive?

            Decidim.traceability.perform_action!(:delete, list, current_user) do
              delete_list
            end
            broadcast(:ok)
          rescue StandardError => e
            broadcast(:invalid, e.message)
          end

          private

          attr_reader :list

          def delete_list
            list.destroy!
          end
        end
      end
    end
  end
end
