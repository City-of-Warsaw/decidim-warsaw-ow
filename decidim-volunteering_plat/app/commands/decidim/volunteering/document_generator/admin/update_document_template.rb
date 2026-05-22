# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Command to update a document template
        class UpdateDocumentTemplate < Decidim::Command
          def initialize(form, template)
            @form = form
            @template = template
          end

          def call
            return broadcast(:invalid) if form.invalid?
            return broadcast(:invalid) unless template.editable?(form.current_user)

            transaction do
              update_template!
            end

            broadcast(:ok, @template)
          end

          private

          attr_reader :form, :template

          def update_template!
            @template = template.create_new_version!(
              author: form.current_user,
              name: form.name,
              content: form.content,
              decidim_volunteering_offer_id: form.decidim_volunteering_offer_id
            )
            
            # Log the creation of new version
            Decidim.traceability.perform_action!(
              :create,
              @template,
              form.current_user,
              extra: { 
                original_template_id: template.id,
                previous_version: template.template_version
              }
            )
          end
        end
      end
    end
  end
end
