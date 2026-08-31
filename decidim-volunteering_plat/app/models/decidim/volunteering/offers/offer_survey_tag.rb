# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferSurveyTag < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_survey_tags"

        belongs_to :offer_survey,
                   class_name: "Decidim::Volunteering::Offers::OfferSurvey",
                   foreign_key: "decidim_volunteering_offer_survey_id"
        belongs_to :offer_tag,
                   class_name: "Decidim::Volunteering::Offers::OfferTag",
                   foreign_key: "decidim_volunteering_offer_tag_id"

        validates :offer_survey, presence: true
        validates :offer_tag, presence: true
        validates :decidim_volunteering_offer_tag_id, uniqueness: { scope: :decidim_volunteering_offer_survey_id }
        validate :same_offer_validation

        private

        def same_offer_validation
          return unless offer_survey && offer_tag

          return if offer_survey.offer.id == offer_tag.decidim_volunteering_offer_id

          errors.add(:offer_tag, "must belong to the same offer as the survey")
        end
      end
    end
  end
end
