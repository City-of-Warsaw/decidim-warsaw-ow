# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Command to destroy a document template
        class DestroyDocumentTemplate < Decidim::Command
          def initialize(template, user)
            @template = template
            @user = user
          end

          def call
            return broadcast(:error) unless template.deletable?(user)

            transaction do
              destroy_template!
            end

            broadcast(:ok)
          end

          private

          attr_reader :template, :user

          def destroy_template!
            Decidim.traceability.perform_action!(
              :soft_delete,
              template,
              user
            ) do
              template.soft_delete!
            end
          end
        end
      end
    end
  end
end
