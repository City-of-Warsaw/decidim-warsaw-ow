# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module AdminLog
        # This class holds the logic to present a `Decidim::Volunteering::DocumentGenerator::DocumentTemplate`
        # for the `AdminLog` log.
        class DocumentTemplatePresenter < Decidim::Log::BasePresenter
          private

          def diff_fields_mapping
            {
              name: :i18n,
              content: :i18n,
              template_type: :string,
              published: :boolean
            }
          end

          def i18n_labels_scope
            "activemodel.attributes.document_template"
          end

          def action_string
            case action
            when "create", "publish", "update", "unpublish"
              "decidim.volunteering.document_generator.admin_log.document_template.#{action}"
            else
              super
            end
          end
        end
      end
    end
  end
end
