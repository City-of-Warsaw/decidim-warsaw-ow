# frozen_string_literal: true

module Decidim
  module Volunteering
    module WithGivenConsents
      extend ActiveSupport::Concern
      included do

        def given_consents
          (consents || {}).transform_values { |value| value == true ? Time.zone.now.to_i : nil }
        end

        private

        def consents
          {}
        end
      end
    end
  end
end
