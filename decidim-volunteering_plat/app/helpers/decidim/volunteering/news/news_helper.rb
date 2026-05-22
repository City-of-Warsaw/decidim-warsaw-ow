# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module NewsHelper

        def schema_json
          Decidim::Volunteering::News::NewsSchemaOrgService.new(@news).build
        end
      end
    end
  end
end
