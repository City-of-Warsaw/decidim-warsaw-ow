# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module Offers
          # Event triggered when a new survey is published for volunteers
          # This notifies volunteers assigned to the offer about the new survey
          # 
          # IMPORTANT: Uses offer as resource (not survey) to avoid cascade deletion
          class NewOfferSurveyEvent < Decidim::Events::SimpleEvent

            def notification_title
              I18n.t(
                "decidim.admin.volunteering.offers.offer_surveys.notifications.new_survey.title_and_body",
                title: title_text,
                body: body_text
              )
            end

            private

            def title_text
              I18n.t("decidim.admin.volunteering.offers.offer_surveys.notifications.new_survey.title")
            end

            def body_text
              I18n.t(
                "decidim.admin.volunteering.offers.offer_surveys.notifications.new_survey.body",
                offer_title: prepared_offer_title
              )
            end

            def prepared_survey_title
              title = extra[:survey_title] || resource.questionnaire.title
              content_tag(:q, translated_attribute(title), class: "font-bold")
            end

            def prepared_offer_title
              title = extra[:offer_title] || resource.title
              content_tag(:q, translated_attribute(title), class: "font-bold")
            end
          end
        end
      end
    end
  end
end
