# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class MessageUser < Decidim::Command
          def initialize(application, user)
            @application = application
            @user = user
          end

          def call
            Decidim::Volunteering::Offers::Admin::ApplicationMessageUserMailer.send_message_to_user(@application).deliver_now
            # send_notification
            broadcast(:ok, @application)
          end

        end
      end
    end
  end
end
