# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module AdminLog
        # This class holds the logic to present a `Decidim::Volunteering::DocumentGenerator::GeneratedDocument`
        # for the `AdminLog` log.
        class GeneratedDocumentPresenter < Decidim::Log::BasePresenter
          private

          def diff_fields_mapping
            {
              custom_name: :string,
              status: :string,
              generated_at: :date,
              valid_until: :date
            }
          end

          def i18n_labels_scope
            "activemodel.attributes.generated_document"
          end

          def action_string
            case action
            when "create", "delete", "generate", "update_status"
              "decidim.volunteering.document_generator.admin_log.generated_document.#{action}"
            else
              super
            end
          end
        end
      end
    end
  end
end
