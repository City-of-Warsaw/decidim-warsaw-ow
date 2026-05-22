module Decidim
  module Volunteering
    module Offers
      module Admin
        module Offers
          class WorkCardUpdatedEvent < Decidim::Events::SimpleEvent
            def notification_title
              I18n.t(
                "decidim.volunteering.admin.work_cards.notifications.work_card_updated.title_and_body",
                title: title_text,
                body: body_text
              )
            end

            private

            def title_text
              I18n.t("decidim.volunteering.admin.work_cards.notifications.work_card_updated.title")
            end

            def body_text
              I18n.t(
                "decidim.volunteering.admin.work_cards.notifications.work_card_updated.body",
                file_name: prepared_file_name,
                offer_title: prepared_offer_title
              )
            end

            def prepared_file_name
              file_name = I18n.t("decidim.volunteering.admin.work_cards.notifications.work_card_name")
              content_tag(:q, file_name, class: "font-bold")
            end

            def prepared_offer_title
              content_tag(:q, translated_attribute(resource.offer.title), class: "font-bold")
            end
          end
        end
      end
    end
  end
end