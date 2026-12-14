# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferTag < ApplicationRecord
        include Decidim::Volunteering::Ransackable

        self.table_name = "decidim_volunteering_offer_tags"

        belongs_to :offer,
                   class_name: "Decidim::Volunteering::Offer",
                   foreign_key: "decidim_volunteering_offer_id"
        
        has_many :offer_event_tags, class_name: "Decidim::Volunteering::Offers::OfferEventTag", foreign_key: "decidim_volunteering_offer_tag_id", dependent: :destroy
        has_many :offer_events, through: :offer_event_tags, source: :offer_event

        has_many :offer_survey_tags,
                 class_name: "Decidim::Volunteering::Offers::OfferSurveyTag",
                 foreign_key: "decidim_volunteering_offer_tag_id",
                 dependent: :destroy
        has_many :offer_surveys, through: :offer_survey_tags, source: :offer_survey

        has_many :offer_application_tags,
                 dependent: :destroy,
                 class_name: "Decidim::Volunteering::Offers::OfferApplicationTag",
                 foreign_key: "decidim_volunteering_offer_tag_id"

        has_many :offer_applications,
                 through: :offer_application_tags,
                 source: :offer_application,
                 class_name: "Decidim::Volunteering::Offers::OfferApplication"

        validates :name, presence: true
        validates :offer, presence: true
        validates :name, uniqueness: { scope: :decidim_volunteering_offer_id }

        scope :by_offer, ->(offer) { where(offer: offer) }
        scope :targeted_by_events, -> { joins(:offer_event_tags).distinct }

        def targeted_events_count
          offer_event_tags.count
        end

        def used_in_events?
          targeted_events_count > 0
        end
      end
    end
  end
end

