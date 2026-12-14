# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferSurveyPresenter < Decidim::ResourcePresenter

        def model
          __getobj__
        end

        def title(html_escape: false, all_locales: false)
          return unless model || model&.questionnaire

          super model.questionnaire.title, html_escape, all_locales
        end
      end
    end
  end
end
