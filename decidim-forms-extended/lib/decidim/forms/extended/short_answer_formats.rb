# frozen_string_literal: true

module Decidim
  module Forms
    module Extended
      class ShortAnswerFormats
        def self.formats_for_select
          [
            [I18n.t("decidim.forms.extended.short_answer_formats.email"), :email],
            [I18n.t("decidim.forms.extended.short_answer_formats.phone_number"), :phone_number],
          ]
        end
      end
    end
  end
end
