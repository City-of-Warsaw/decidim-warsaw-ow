# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module Offers
          # Event triggered when a volunteer who was registered for an offer deletes their account
          # This notifies organizers about the volunteer account deletion
          # Applies to both self-deletion and admin-initiated deletion
          class VolunteerAccountDeletedEvent < Decidim::Events::SimpleEvent
            # Only generate in-app notifications — the email is handled separately
            # by VolunteerAccountDeletedMailer which includes the volunteer's name
            def types
              @types ||= [:notification]
            end

            def notification_title
              I18n.t(
                "decidim.volunteering.offers.notifications.volunteer_account_deleted.title_and_body",
                title: title_text,
                body: body_text
              )
            end

            private

            def title_text
              I18n.t("decidim.volunteering.offers.notifications.volunteer_account_deleted.title")
            end

            def body_text
              I18n.t("decidim.volunteering.offers.notifications.volunteer_account_deleted.body")
            end
          end
        end
      end
    end
  end
end
