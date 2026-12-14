# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      # Returns a translated field as plain text in the requested locale.
      # An empty translation falls back to Polish, so the result does not depend on the organization settings.
      module LocalizedText
        private

        def text(attribute)
          return attribute.to_s unless attribute.is_a?(Hash)

          attribute[@locale.to_s].presence || attribute[Decidim::PRIMARY_LOCALE].presence || ""
        end
      end
    end
  end
end
