# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class OrganizerEvents < PublicEvents

        def filter_by_recipient(query)
          query.where(":recipients = ANY (recipients)", recipients: Decidim::VolunteeringPlat.role("organizer"))
        end
      end
    end
  end
end
