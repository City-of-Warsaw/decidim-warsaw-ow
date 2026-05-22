# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Command that toggles visibility of a generated document
        class ToggleDocumentVisibility < Decidim::Command
          def initialize(document, current_user)
            @document = document
            @current_user = current_user
          end

          def call
            return broadcast(:invalid) unless @document.present?

            transaction do
              toggle_document_visibility!
              log_action
            end

            broadcast(:ok, @document)
          end

          private

          attr_reader :document, :current_user

          def toggle_document_visibility!
            @document.toggle_visibility!
          end

          def log_action
            action = @document.visible_to_volunteers? ? :publish : :unpublish
            
            Decidim.traceability.perform_action!(
              action,
              @document,
              @current_user,
              visible_to_volunteers: @document.visible_to_volunteers
            )
          end
        end
      end
    end
  end
end
