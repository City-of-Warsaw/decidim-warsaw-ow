module Decidim
  module Volunteering
    module Accounts
      class UserAdditionalDataLanguage < ApplicationRecord
        self.table_name = "decidim_volunteering_user_additional_data_languages"

        belongs_to :language,
                   class_name: "Decidim::VolunteeringPlat::DecidimVolunteeringLanguage",
                   foreign_key: "decidim_volunteering_language_id"

        belongs_to :language_proficiency_level,
                   class_name: "Decidim::VolunteeringPlat::DecidimVolunteeringLanguageProficiencyLevel",
                   foreign_key: "decidim_volunteering_language_proficiency_level_id"

        belongs_to :user_additional_data,
                   class_name: "Decidim::Volunteering::Accounts::UserAdditionalData",
                   foreign_key: "decidim_volunteering_user_additional_data_id"
      end
    end
  end
end
