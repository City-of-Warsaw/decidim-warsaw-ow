# frozen_string_literal: true

module Decidim
  module Volunteering
    class Position < ApplicationRecord
      self.table_name = "decidim_volunteering_offer_positions"

      include Decidim::Loggable
      include Decidim::Volunteering::Ransackable
      include Decidim::TranslatableResource

      belongs_to :offer, class_name: "Decidim::Volunteering::Offer", foreign_key: "decidim_volunteering_offer_id"
      
      # Specific many-to-many association for event targeting
      has_many :offer_event_positions, class_name: "Decidim::Volunteering::Offers::OfferEventPosition", foreign_key: "decidim_volunteering_offer_position_id", dependent: :destroy
      has_many :offer_events, through: :offer_event_positions, source: :offer_event

      # Polymorphic tagging associations
      has_many :offer_taggings,
               class_name: "Decidim::Volunteering::Offers::OfferApplicationTag",
               foreign_key: "decidim_volunteering_offer_tag_id",
               dependent: :destroy
      has_many :offer_tags, through: :offer_taggings, source: :offer_tag

      has_many :offer_application_positions,
               class_name: "Decidim::Volunteering::Offers::OfferApplicationPosition",
               foreign_key: "decidim_volunteering_offer_position_id",
               dependent: :destroy

      has_many :offer_survey_positions,
               class_name: "Decidim::Volunteering::Offers::OfferSurveyPosition",
               foreign_key: "decidim_volunteering_offer_position_id",
               dependent: :destroy

      has_many :applications,
               through: :offer_application_positions,
               source: :application

      translatable_fields :title
      translatable_fields :description

      scope :tagged_with, ->(tag) { joins(:offer_taggings).where(offer_taggings: { decidim_volunteering_offer_tag_id: tag.id }) }
      scope :with_tags, -> { joins(:offer_taggings).distinct }

      def self.log_presenter_class_for(_log)
        Decidim::Volunteering::Offers::AdminLog::OfferPositionPresenter
      end
    end
  end
end
