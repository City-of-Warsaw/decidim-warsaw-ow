# frozen_string_literal: true

module Decidim
  module Forms
    module Extended
      module Admin
        module FormHelper

          QUESTION_TYPE = {
            short_response: { icon_name: "short-text", background: "bg-[#00B1D11A]" },
            long_response: { icon_name: "long-text", background: "bg-[#000A5A0D]" },
            single_option: { icon_name: "single-choice", background: "bg-[#FDC41F1A]" },
            multiple_option: { icon_name: "multiple-choice", background: "bg-[#FF00001A]" },
            files: { icon_name: "attachment", background: "bg-neutral-25" },
          }.freeze

          def question_icon(type)
            return if type.blank?

            ow_icon(QUESTION_TYPE[type.to_sym][:icon_name])
          end
        end
      end
    end
  end
end
