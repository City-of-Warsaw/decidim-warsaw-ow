# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class VolunteerAccountDeletedMailer < Decidim::ApplicationMailer
        helper TranslatableAttributes

        def notify_organizer_about_deleted_account(user, event, volunteer_name: nil)
          @user = user
          @event = event
          @organization = user.organization
          @recipient = event.user.email
          @volunteer_name = volunteer_name.presence || "#{user.additional_data&.first_name} #{user.additional_data&.last_name}".strip

          subject = I18n.t("subject", scope: "decidim.volunteering.events.mailer.account_deleted")

          mail(to: @recipient, subject:)
        end
      end
    end
  end
end
