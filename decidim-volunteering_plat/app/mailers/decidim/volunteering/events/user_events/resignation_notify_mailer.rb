# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module UserEvents
        class ResignationNotifyMailer < Decidim::ApplicationMailer
          include Decidim::TranslationsHelper
          include ActionView::Helpers::SanitizeHelper
          include Decidim::ApplicationHelper

          helper Decidim::ResourceHelper
          helper Decidim::TranslationsHelper
          helper Decidim::ApplicationHelper

          def notify_organizer(application, user)
            with_user(user) do
              @organization = user.organization
              @application = application
              subject = I18n.t("cancel.subject", scope: "decidim.volunteering.events.admin.mailer.event_cancel_mailer")
              # mail(to: application.user.email, subject:)
            end
          end
        end
      end
    end
  end
end
