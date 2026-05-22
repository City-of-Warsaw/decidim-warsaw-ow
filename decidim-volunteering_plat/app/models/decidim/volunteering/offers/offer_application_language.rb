module Decidim
  module Volunteering
    module Offers
      class OfferApplicationLanguage < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_application_languages"

        belongs_to :language,
                   class_name: "Decidim::VolunteeringPlat::DecidimVolunteeringLanguage",
                   foreign_key: "decidim_volunteering_language_id"

        belongs_to :language_proficiency_level,
                   class_name: "Decidim::VolunteeringPlat::DecidimVolunteeringLanguageProficiencyLevel",
                   foreign_key: "decidim_volunteering_language_proficiency_level_id"

        belongs_to :offer_application,
                   class_name: "Decidim::Volunteering::Offers::OfferApplication",
                   foreign_key: "decidim_volunteering_offer_application_id"
      end
    end
  end
end
