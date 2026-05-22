# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class SurveyStatusCell < StatusCell

        protected

        def content
          t(status_key, scope: "decidim.volunteering.offers.admin.offer_surveys.index")
        end

        def success?
          model.questionnaire.published? && !model.finished?
        end

        def warning?
          !model.questionnaire.published? && !model.finished?
        end

        private

        def status_key
          return "finished" if model.finished?

          return "published" if model.questionnaire.published?

          "unpublished"
        end
      end
    end
  end
end
