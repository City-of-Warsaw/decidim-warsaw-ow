# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class BenefitsCell < Decidim::ViewModel

        def benefits
          volunteer_benefits = model.volunteer_benefits
                                    .map { |benefit| t(benefit, scope: "decidim.volunteering.offers.type_of_benefits") }
          volunteer_extra_benefits = model.extra_benefits.map { |benefit| translated_attribute(benefit.title) }
          volunteer_benefits.concat(volunteer_extra_benefits)
                            .sort_by { |value| ActiveSupport::Inflector.transliterate(value).downcase }
        end
      end
    end
  end
end
