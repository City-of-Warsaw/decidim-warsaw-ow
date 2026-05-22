# frozen_string_literal: true

module Decidim
  module Volunteering
    module Messaging
      # Mailer for daily digest of unread messages
      class UnreadMessagesDigestMailer < ApplicationMailer
        helper Decidim::SanitizeHelper
        helper Decidim::TranslationsHelper

        # Sends daily digest of unread messages to a user
        #
        # @param user_id [Integer] The ID of the user receiving the digest
        # @param unread_count [Integer] Number of unread messages
        # EMAIL_WIADOMOSC_PODSUMOWANIE_W_O_P
        def daily_digest(user_id, unread_count)
          begin
            @user = Decidim::User.find(user_id)
          rescue ActiveRecord::RecordNotFound => e
            Rails.logger.error("UnreadMessagesDigestMailer: Could not find user - #{e.message}")
            return
          end

          return if @user.email.blank?
          return if @user.deleted_at.present?

          @unread_count = unread_count
          @organization = @user.organization

          with_user(@user) do
            @subject = I18n.t("decidim.volunteering.messaging.mailer.unread_messages_digest.subject")

            mail(
              to: @user.email,
              subject: @subject,
              from: default_from_address
            )
          end
        end

        private

        def default_from_address
          organization_name = translated_attribute(@organization&.name) if @organization&.name.present?
          organization_name.present? ? "#{organization_name} <#{Decidim.config.mailer_sender}>" : Decidim.config.mailer_sender
        end
      end
    end
  end
end
