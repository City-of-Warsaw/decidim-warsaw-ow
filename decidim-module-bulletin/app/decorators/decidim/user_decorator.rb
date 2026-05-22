# This decorator adds update event publishing to Decidim::User
module Decidim
  module UserDecorator
    extend ActiveSupport::Concern

    included do
      # Add callback to publish events on update for newsletter
      after_update :publish_update_event
    end

    private

    def publish_update_event
      # Only publish if there are relevant changes
      return unless relevant_changes_for_newsletter?

      ActiveSupport::Notifications.instrument(
        "decidim.user.updated",
        user: self,
        changes: saved_changes,
        organization: organization,
        timestamp: Time.current
      )
    end

    def relevant_changes_for_newsletter?
      # Define which changes you care about for newsletter
      relevant_attributes = %w[
        email
        accepted_tos_version
        deleted_at
      ]

      (saved_changes.keys & relevant_attributes).any?
    end

    def user_visible_changes?
      # Define which changes should trigger a notification email to user
      # Only send notifications for explicit user data changes
      user_relevant_attributes = %w[
        email
        name
        nickname
        personal_url
        about
        locale
      ]

      # Get only the relevant changes
      relevant_changes = saved_changes.keys & user_relevant_attributes

      # Check if unconfirmed_email changed (email change in progress)
      email_change_in_progress = saved_changes.key?("unconfirmed_email") && !saved_changes["unconfirmed_email"][1].nil?

      # Don't send notification if no relevant changes and no email change
      return false if relevant_changes.empty? && !email_change_in_progress

      # Don't send notification during email confirmation (when confirmed_at changes)
      # This happens when user clicks confirmation link
      if saved_changes.key?("confirmed_at") && saved_changes.key?("email")
        return false
      end

      true
    end
  end
end
