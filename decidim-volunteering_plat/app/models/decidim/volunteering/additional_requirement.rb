# frozen_string_literal: true

module Decidim
  module Volunteering
    class AdditionalRequirement < ApplicationRecord
      self.table_name = "decidim_volunteering_offer_additional_requirements"

      include Decidim::TranslatableResource

      belongs_to :offer, class_name: "Decidim::Volunteering::Offer", foreign_key: "decidim_volunteering_offer_id"

      translatable_fields :title
    end
  end
end
