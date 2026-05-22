# frozen_string_literal: true

module Decidim
  # A custom mailer for Decidim so we can notify users
  # when their account was blocked
  class BlockUserMailer < ApplicationMailer
    # EMAIL_ZAWIESZENIE_KONTA_W_O_P
    def notify(user, justification)
      with_user(user) do
        @user = user
        @organization = user.organization
        @justification = justification
        subject = I18n.t(
          "decidim.block_user_mailer.notify.subject",
          organization_name: organization_name(@organization),
          justification: @justification
        )

        mail(to: user.email, subject:)
      end
    end
  end
end
