# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module UserHelper
      extend ActiveSupport::Concern
      included do

        def calculate_age(birth_date)
          return nil if birth_date.blank?

          now = Time.zone.today
          age = now.year - birth_date.year
          age -= 1 if birth_date.to_date.change(year: now.year) > now
          age
        end
      end
    end
  end
end
