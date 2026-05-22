# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module Offers
          # Event triggered when a new file or document is shared with volunteers
          # This notifies volunteers who have access to the shared file based on
          # their position or task team assignment
          # 
          # IMPORTANT: Uses offer as resource to avoid cascade deletion
          class NewOfferFileEvent < Decidim::Events::SimpleEvent
            def notification_title
              I18n.t(
                "decidim.volunteering.admin.work_cards.notifications.new_offer_file.title_and_body",
                title: title_text,
                body: body_text
              )
            end

            private

            def title_text
              I18n.t("decidim.volunteering.admin.work_cards.notifications.new_offer_file.title")
            end

            def body_text
              I18n.t(
                "decidim.volunteering.admin.work_cards.notifications.new_offer_file.body",
                file_name: prepared_file_name,
                offer_title: prepared_offer_title
              )
            end

            def prepared_file_name
              file_name = extra[:file_name] || "document"
              content_tag(:q, file_name, class: "font-bold")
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
