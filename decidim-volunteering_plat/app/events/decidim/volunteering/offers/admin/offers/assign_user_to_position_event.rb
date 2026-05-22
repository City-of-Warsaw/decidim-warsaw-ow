module Decidim
  module Volunteering
    module Offers
      module Admin
        module Offers
          # Event triggered when a volunteer is assigned to a new position
          # This notifies the volunteer about their new assignment
          #
          # IMPORTANT: Uses offer as resource (not position) to avoid cascade deletion
          # Position details are passed in extra hash for stability
          class AssignUserToPositionEvent < Decidim::Events::SimpleEvent
            def notification_title
              I18n.t(
                "decidim.admin.volunteering.offers.positions.notifications.user_assigned_to_position.title_and_body",
                title: title_text,
                body: body_text
              )
            end

            private

            def title_text
              I18n.t("decidim.admin.volunteering.offers.positions.notifications.user_assigned_to_position.title")
            end

            def body_text
              I18n.t(
                "decidim.admin.volunteering.offers.positions.notifications.user_assigned_to_position.body",
                position_name: prepared_position_name,
                offer_title: prepared_offer_title
              )
            end

            def prepared_position_name
              # Use position title from extra hash if available (for stability)
              title = extra[:position_title] || resource.title
              content_tag(:q, translated_attribute(title), class: "font-bold")
            end

            def prepared_offer_title
              # Use offer title from extra hash if available (for consistency)
              title = extra[:offer_title] || resource.title
              content_tag(:q, translated_attribute(title), class: "font-bold")
            end
          end
        end
      end
    end
  end
end
