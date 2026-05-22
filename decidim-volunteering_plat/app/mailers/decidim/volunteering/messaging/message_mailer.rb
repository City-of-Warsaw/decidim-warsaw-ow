# frozen_string_literal: true

module Decidim
  module Volunteering
    module Messaging
      # Mailer for message notifications
      class MessageMailer < ApplicationMailer
        helper Decidim::SanitizeHelper
        helper Decidim::TranslationsHelper

        # Sends an email notification about a new message
        #
        # @param message_id [Integer] The ID of the message that was sent
        # @param recipient_id [Integer] The ID of the user receiving the notification
        # EMAIL_WIADOMOSC_W_O_P
        def new_message_notification(message_id, recipient_id)
          # Load the objects from IDs to avoid serialization issues
          begin
            @message = Decidim::Volunteering::Messaging::Message.find(message_id)
            @recipient = Decidim::User.find(recipient_id)
          rescue ActiveRecord::RecordNotFound => e
            Rails.logger.error("MessageMailer: Could not find record - #{e.message}")
            return
          end

          return unless @message.send_email_notification
          return if @recipient.email.blank?

          @organization = @message.organization

          with_user(@recipient) do
            @subject = I18n.t("decidim.volunteering.messaging.mailer.new_message_notification.subject")

            mail(
              to: @recipient.email,
              subject: @subject,
              from: @organization.smtp_settings&.dig("from_email") || default_from_address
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
