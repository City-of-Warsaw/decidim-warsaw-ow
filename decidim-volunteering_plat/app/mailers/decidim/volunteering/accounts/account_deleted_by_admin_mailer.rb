# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      class AccountDeletedByAdminMailer < Decidim::ApplicationMailer
        helper TranslatableAttributes

        def notify_user_about_account_deletion(user_email, organization)
          @organization = organization

          subject = I18n.t("subject", scope: "decidim.volunteering.accounts.mailer.account_deleted_by_admin")

          mail(to: user_email, subject:)
        end
      end
    end
  end
end
