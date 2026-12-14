# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      # This class holds a Form to save the questionnaire answers from Decidim's public page
      class ResponseChoiceForm < Decidim::Form
        attribute :body, String
        attribute :custom_body, String
        attribute :position, Integer
        attribute :response_option_id, Integer
        attribute :matrix_row_id, Integer

        validates :response_option_id, presence: true
      end
    end
  end
end
