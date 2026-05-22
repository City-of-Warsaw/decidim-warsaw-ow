# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module Offers
          # Event triggered when a volunteer gives praise to an organizer
          # This notifies organizers of the offer's institution about the received praise
          #
          # IMPORTANT: Uses offer as resource to avoid cascade deletion issues
          # SYSTEM_POCHWAŁA_O
          class NewOrganizerPraiseEvent < Decidim::Events::SimpleEvent
            def notification_title
              title_text = I18n.t("decidim.volunteering.offers.notifications.new_organizer_praise.title")
              body_text = I18n.t("decidim.volunteering.offers.notifications.new_organizer_praise.body")

              ("<p><strong>#{title_text}</strong></p><p>#{body_text}</p>").html_safe
            end

            # Disable automatic email sending - only system notifications
            def email_subject
              false
            end
          end
        end
      end
    end
  end
end
