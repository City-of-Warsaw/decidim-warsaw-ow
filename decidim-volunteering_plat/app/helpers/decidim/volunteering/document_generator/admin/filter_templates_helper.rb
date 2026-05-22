# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        module FilterTemplatesHelper

          def status_select_options
            %w(draft published).map { |status| [t("filters.#{status}", scope: "decidim.admin.document_generator.generated_documents"), status] }
          end

          def template_type_select_options
            %w(own city_provided).map { |type| [t("filters.#{type}", scope: "decidim.admin.document_generator.generated_documents"), type] }
          end
        end
      end
    end
  end
end
