# frozen_string_literal: true

module Decidim
  class UserUpdateMailer < ApplicationMailer
    def notify(user, updates, email_only_change: false)
      with_user(user) do
        @user = user
        @organization = user.organization
        @updates = format_array(updates)
        @email_only_change = email_only_change
        mail(to: user.email, subject: I18n.t(
          "decidim.user_update_mailer.subject"
        ))
      end
    end

    private

    def format_array(updates)
      last_update = updates.last
      case updates.length
      when 1
        updates.first
      else
        I18n.t("decidim.user_update_mailer.notify.update_fields", updates: updates[0..-2].join(", "), last_update:, count: updates.length)
      end
    end
  end
end
