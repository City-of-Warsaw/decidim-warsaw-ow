# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferSurveyPosition < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_survey_positions"

        belongs_to :offer_survey,
                   class_name: "Decidim::Volunteering::Offers::OfferSurvey",
                   foreign_key: "decidim_volunteering_offer_survey_id"
        belongs_to :position,
                   class_name: "Decidim::Volunteering::Position",
                   foreign_key: "decidim_volunteering_offer_position_id"
      end
    end
  end
end
