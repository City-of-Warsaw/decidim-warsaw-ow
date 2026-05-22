# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferFunctionalityStatusCell < StatusCell

        protected

        def content
          t(module_enabled? ? "active" : "disabled", scope: "decidim.admin.volunteering.offers.functionalities.status")
        end

        def module_enabled?
          offer.modules.include?(module_name.to_s)
        end

        def module_name
          options[:module_name]
        end

        def success?
          module_enabled?
        end
      end
    end
  end
end
