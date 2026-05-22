# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Command to destroy a generated document
        class DestroyGeneratedDocument < Decidim::Command
          def initialize(generated_document, user)
            @generated_document = generated_document
            @user = user
          end

          def call
            transaction do
              destroy_generated_document!
            end

            broadcast(:ok)
          rescue StandardError
            broadcast(:error)
          end

          private

          attr_reader :generated_document, :user

          def destroy_generated_document!
            Decidim.traceability.perform_action!(
              :soft_delete,
              generated_document,
              user
            ) do
              generated_document.soft_delete!
            end
          end
        end
      end
    end
  end
end
