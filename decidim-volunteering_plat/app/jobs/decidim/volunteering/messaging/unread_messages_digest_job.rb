# frozen_string_literal: true

module Decidim
  module Volunteering
    module Messaging
      # Background job to send daily digest emails to users with unread messages
      class UnreadMessagesDigestJob < ApplicationJob
        queue_as :default

        def perform
          Rails.logger.info "Starting UnreadMessagesDigestJob at #{Time.current}"

          organizations.each do |organization|
            process_organization(organization)
          end

          Rails.logger.info "Completed UnreadMessagesDigestJob at #{Time.current}"
        end

        private

        def organizations
          Decidim::Organization.all
        end

        def process_organization(organization)
          Rails.logger.info "Processing organization: #{organization.name} (ID: #{organization.id})"

          # Get users with unread messages from last 24 hours
          users_with_unread = find_users_with_unread_messages(organization)

          Rails.logger.info "Found #{users_with_unread.count} users with unread messages in organization #{organization.id}"

          # Fix: Use find_each for memory-efficient batch processing
          users_with_unread.each do |user_data|
            send_digest_to_user(user_data[:user], user_data[:unread_count])
          end
        end

        def find_users_with_unread_messages(organization)
          # Find all users who have at least one unread message from last 24 hours
          # and want to receive daily digest notifications

          # Get message recipients from last 24 hours that are unread
          yesterday = 24.hours.ago

          unread_recipients = Decidim::Volunteering::Messaging::MessageRecipient
                                .joins(:message)
                                .joins("INNER JOIN decidim_users ON decidim_users.id = decidim_volunteering_message_recipients.decidim_recipient_id")
                                .where("decidim_volunteering_messages.decidim_organization_id = ?", organization.id)
                                .where("decidim_volunteering_messages.created_at >= ?", yesterday)
                                .where("decidim_volunteering_message_recipients.read_at IS NULL")
                                .where("decidim_users.deleted_at IS NULL")
                                .select("decidim_users.id as user_id, COUNT(*) as unread_count")
                                .group("decidim_users.id")

          # Fix N+1: Preload users in batch instead of individual find_by calls
          user_ids = unread_recipients.map(&:user_id)
          users_by_id = Decidim::User.where(id: user_ids).index_by(&:id)
          unread_counts_by_user_id = unread_recipients.each_with_object({}) do |recipient_data, hash|
            hash[recipient_data.user_id] = recipient_data.unread_count
          end

          users_with_counts = []

          users_by_id.each do |user_id, user|
            next unless wants_digest_notification?(user)

            users_with_counts << {
              user: user,
              unread_count: unread_counts_by_user_id[user_id]
            }
          end

          users_with_counts
        end

        def wants_digest_notification?(user)
          # Check notification settings based on user role
          # Default is false (opt-in) as specified in requirements
          settings = user.notification_settings || {}

          return false if user.email.blank?
          return false if user.deleted_at.present?

          if user.volunteer?
            settings.fetch("email_wiadomosc_podsumowanie_w_o_p", false)
          elsif user.organizer?
            settings.fetch("email_wiadomosc_podsumowanie_w_o_p_org", false)
          elsif user.partner?
            settings.fetch("email_wiadomosc_podsumowanie_w_o_p_partner", false)
          else
            false
          end
        end

        def send_digest_to_user(user, unread_count)
          Rails.logger.info "Sending digest to user ID: #{user.id} with #{unread_count} unread messages"

          begin
            Decidim::Volunteering::Messaging::UnreadMessagesDigestMailer
              .daily_digest(user.id, unread_count)
              .deliver_later
          rescue StandardError => e
            Rails.logger.error "Failed to send digest to user #{user.id}: #{e.message}"
            Rails.logger.error e.backtrace.join("\n")
          end
        end
      end
    end
  end
end
