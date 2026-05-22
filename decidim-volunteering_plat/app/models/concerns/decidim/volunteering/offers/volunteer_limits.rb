# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      # Centralized constants for volunteer-related limits
      # This module defines maximum values for tags, positions, and task teams
      # that can be assigned to volunteers and offers
      module VolunteerLimits
        extend ActiveSupport::Concern

        # Maximum number of items that can be created in an offer by organizer
        MAX_TAGS_PER_OFFER = 25
        MAX_POSITIONS_PER_OFFER = 20
        MAX_TASK_TEAMS_PER_OFFER = 30

        # Maximum number of items that can be assigned to a single volunteer
        MAX_TAGS_PER_VOLUNTEER = 10
        MAX_POSITIONS_PER_VOLUNTEER = 5
        MAX_TASK_TEAMS_PER_VOLUNTEER = 5
      end
    end
  end
end
