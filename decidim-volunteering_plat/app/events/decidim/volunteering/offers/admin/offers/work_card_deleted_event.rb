module Decidim
  module Volunteering
    module Offers
      module Admin
        module Offers
          class WorkCardDeletedEvent < Decidim::Events::SimpleEvent
            def notification_title
              I18n.t("decidim.volunteering.admin.work_cards.notifications.work_card_deleted", offer_title: prepared_offer_title)
            end

            private

            def prepared_offer_title
              content_tag(:q, translated_attribute(resource.title), class: "font-bold")
            end
          end
        end
      end
    end
  end
end