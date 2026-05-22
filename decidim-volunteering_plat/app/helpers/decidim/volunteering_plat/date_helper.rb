# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module DateHelper

      def dates_diff_in_days_from_now(date)
        (date.to_date - Time.zone.today.to_date).to_i
      end
    end
  end
end
