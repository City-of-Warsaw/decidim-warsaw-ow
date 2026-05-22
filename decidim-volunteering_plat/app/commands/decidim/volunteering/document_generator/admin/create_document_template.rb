# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Command to create a document template
        class CreateDocumentTemplate < Decidim::Command
          def initialize(form)
            @form = form
          end

          def call
            return broadcast(:invalid) if form.invalid?

            transaction do
              create_template!
            end

            broadcast(:ok, template)
          end

          private

          attr_reader :form, :template

          def create_template!
                        @template = Decidim.traceability.create!(
              Decidim::Volunteering::DocumentGenerator::DocumentTemplate,
              form.current_user,
              organization: form.current_organization,
              author: form.current_user,
              name: form.name,
              content: form.content,
              template_type: form.template_type || "institution",
              decidim_volunteering_offer_id: form.decidim_volunteering_offer_id,
              template_version: 1,
              template_hash: SecureRandom.hex(16)
            )
          end
        end
      end
    end
  end
end
