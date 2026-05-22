# frozen_string_literal: true

module Decidim
  module Forms
    module Extended
      module AnswerForm
        extend ActiveSupport::Concern
        included do

          def label
            translated_attribute(question.body)
          end

          def mandatory_label
            "*"
          end
        end
      end
    end
  end
end
