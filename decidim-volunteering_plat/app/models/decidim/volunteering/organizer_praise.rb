module Decidim
  module Volunteering
    class OrganizerPraise < ApplicationRecord
      self.table_name = "decidim_volunteering_organizer_praises"

      include Decidim::Loggable

      belongs_to :user,
                 foreign_key: "decidim_user_id",
                 class_name: "Decidim::User"
      belongs_to :offer,
                 foreign_key: "decidim_volunteering_offer_id",
                 class_name: "Decidim::Volunteering::Offer"

      validates :user, uniqueness: { scope: :offer }

      def self.log_presenter_class_for(_log)
        Decidim::Volunteering::Institutions::AdminLog::InstitutionPresenter
      end
    end
  end
end
