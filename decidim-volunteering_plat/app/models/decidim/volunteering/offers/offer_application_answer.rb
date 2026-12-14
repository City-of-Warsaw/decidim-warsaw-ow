module Decidim
  module Volunteering
    module Offers
      class OfferApplicationAnswer < ApplicationRecord
        self.table_name = "decidim_volunteering_application_answers"

        belongs_to :offer_application,
                   class_name: "Decidim::Volunteering::Offers::OfferApplication",
                   foreign_key: "decidim_volunteering_offer_applications_id"
        belongs_to :forms_answer,
                   class_name: "Decidim::Forms::Response",
                   foreign_key: "decidim_forms_answer_id"
      end
    end
  end
end