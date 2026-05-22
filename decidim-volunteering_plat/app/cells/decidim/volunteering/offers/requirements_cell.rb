# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class RequirementsCell < Decidim::ViewModel

        def minimal_age
          Decidim::Volunteering::Offer::VOLUNTEER_AGE.key(model.volunteer_age)
        end

        def requirements
          model.additional_requirements
        end
      end
    end
  end
end
