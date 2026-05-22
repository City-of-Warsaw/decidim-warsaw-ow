# frozen_string_literal: true

module Decidim
  module Volunteering
    # Helper module for managing notification preferences for volunteers, organizers, partners, and admins
    # Provides universal methods to filter users by role and notification preference settings
    module NotificationHelper
      extend ActiveSupport::Concern

      # Allowed notification keys for SQL injection prevention
      ALLOWED_NOTIFICATION_KEYS = %w[
        email_oferta_nowa_a
        email_oferta_zgloszenie_o
        email_oferta_status_v
        email_oferta_akceptacja_v
        email_oferta_odrzucenie_v
        email_newsletter
        email_summary
      ].freeze

      # Universal method to get users by role who want to receive specific notification type
      # Avoids N+1 queries by using database-level filtering
      #
      # @param organization [Decidim::Organization] the organization to filter users
      # @param role [String, Symbol] user role: 'admin', 'volunteer', 'organizer', 'partner'
      # @param notification_key [String, Symbol] notification setting key (e.g., 'email_oferta_nowa_a')
      # @param default_value [Boolean] default value if setting is not set (default: true)
      # @return [ActiveRecord::Relation<Decidim::User>] users with notification enabled
      #
      # @example
      #   NotificationHelper.users_with_notification(organization, :admin, :email_oferta_nowa_a)
      #   NotificationHelper.users_with_notification(organization, :volunteer, :email_oferta_zgloszenie_o)
      def self.users_with_notification(organization, role, notification_key, default_value: true)
        role_string = role.to_s
        notification_key_string = notification_key.to_s

        # Validate notification key to prevent SQL injection
        unless ALLOWED_NOTIFICATION_KEYS.include?(notification_key_string) || 
               notification_key_string.match?(/\A[a-z_]+\z/)
          Rails.logger.warn { "Invalid notification key attempted: #{notification_key_string}" }
          return Decidim::User.none
        end

        # Additional sanitization - only allow alphanumeric and underscores
        safe_notification_key = notification_key_string.gsub(/[^a-z0-9_]/i, "")

        users = Decidim::User
                  .where(organization: organization)
                  .where(deleted_at: nil)

        # Filter by role
        case role_string
        when 'admin'
          users = users.where(admin: true)
        when 'volunteer'
          users = users.where("decidim_users.roles @> ARRAY[?]::varchar[]", ["vplat_volunteer"])
        when 'organizer'
          users = users.where("decidim_users.roles @> ARRAY[?]::varchar[]", ["vplat_organizer"])
        when 'partner'
          users = users.where("decidim_users.roles @> ARRAY[?]::varchar[]", ["vplat_partner"])
        else
          return Decidim::User.none
        end

        # Filter by notification setting based on default value
        if default_value
          # Include users who have setting enabled OR don't have it set (default behavior)
          users.where(
            "notification_settings->>? IS NULL OR notification_settings->>? = 'true'",
            safe_notification_key, safe_notification_key
          )
        else
          # Only include users who explicitly enabled it (default is false)
          users.where("notification_settings->>? = 'true'", safe_notification_key)
        end
      end

      # Convenience method for admins with new offer notifications
      # @param organization [Decidim::Organization]
      # @return [ActiveRecord::Relation<Decidim::User>]
      def self.admins_with_new_offer_notifications(organization)
        users_with_notification(organization, :admin, :email_oferta_nowa_a, default_value: true)
      end

      # Check if a specific user wants to receive a specific notification type
      #
      # @param user [Decidim::User] the user to check
      # @param notification_key [String, Symbol] notification setting key
      # @param default_value [Boolean] default value if setting is not set
      # @return [Boolean] true if user wants notifications
      def self.user_wants_notification?(user, notification_key, default_value: true)
        return false unless user

        settings = user.notification_settings || {}
        settings.fetch(notification_key.to_s, default_value)
      end

      module ClassMethods
        # Delegate to module methods for compatibility when included in classes
        def users_with_notification(organization, role, notification_key, default_value: true)
          Decidim::Volunteering::NotificationHelper.users_with_notification(organization, role, notification_key, default_value: default_value)
        end

        def admins_with_new_offer_notifications(organization)
          Decidim::Volunteering::NotificationHelper.admins_with_new_offer_notifications(organization)
        end

        def user_wants_notification?(user, notification_key, default_value: true)
          Decidim::Volunteering::NotificationHelper.user_wants_notification?(user, notification_key, default_value: default_value)
        end
      end

      # Instance method to check if user wants specific notification
      # @param notification_key [String, Symbol] notification setting key
      # @param default_value [Boolean] default value if not set
      # @return [Boolean]
      def wants_notification?(notification_key, default_value: true)
        self.class.user_wants_notification?(self, notification_key, default_value: default_value)
      end
    end
  end
end
