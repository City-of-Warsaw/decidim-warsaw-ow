# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module UserEvents
        class NotifyPartner < Decidim::Command
          def initialize(application)
            @application = application
            @user = application.event.user
          end

          def call
            Decidim::Volunteering::Events::UserEvents::ResignationNotifyMailer.notify_organizer(@application, @user).deliver_now
            broadcast(:ok, @application)
          end
        end
      end
    end
  end
end
