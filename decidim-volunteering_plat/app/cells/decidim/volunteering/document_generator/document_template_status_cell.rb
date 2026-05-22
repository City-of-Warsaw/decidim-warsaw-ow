# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      class DocumentTemplateStatusCell < StatusCell

        protected

        def content
          key = model.administrator_template? ? "provided_by_administrator" : "institution"
          t(key, scope: "decidim.admin.document_generator.templates")
        end

        def success?
          model.institution_template?
        end

        def warning?
          model.administrator_template?
        end
      end
    end
  end
end
