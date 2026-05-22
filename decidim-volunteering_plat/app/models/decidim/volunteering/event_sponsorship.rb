module Decidim
  module Volunteering
    class EventSponsorship < ApplicationRecord
      self.table_name = "decidim_volunteering_event_sponsorships"

      belongs_to :event,
                 class_name: "Decidim::Volunteering::Event",
                 foreign_key: "decidim_volunteering_event_id"
    end
  end
end
