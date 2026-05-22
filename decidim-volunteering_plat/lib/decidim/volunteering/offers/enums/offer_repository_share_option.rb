# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Enums
        module OfferRepositoryShareOption

          ALL = "all"

          NONE = "none"

          POSITION = "position_share"

          TASK_TEAM = "task_team_share"

          def self.options
            [ALL, NONE, POSITION, TASK_TEAM]
          end
        end
      end
    end
  end
end
