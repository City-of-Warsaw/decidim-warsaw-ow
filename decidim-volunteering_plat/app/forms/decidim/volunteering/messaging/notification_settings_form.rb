# frozen_string_literal: true

module Decidim
  module Volunteering
    module Messaging
      # Form for managing user messaging notification settings
      class NotificationSettingsForm < Decidim::Form
        attribute :messaging_email_notifications_enabled, Boolean
        attribute :messaging_digest_frequency, String
        attribute :messaging_notification_scopes, Hash

        validates :messaging_digest_frequency, 
                  inclusion: { in: %w[immediate daily weekly never] }

        def map_model(model)
          self.messaging_email_notifications_enabled = model["messaging_email_notifications_enabled"]
          self.messaging_digest_frequency = model["messaging_digest_frequency"]
          self.messaging_notification_scopes = model["messaging_notification_scopes"] || {}
        end

        def messaging_notification_scopes
          super || {}
        end

        # Helper methods for scopes
        def scope_enabled?(scope)
          messaging_notification_scopes[scope.to_s] == true
        end

        def enable_scope(scope)
          self.messaging_notification_scopes ||= {}
          self.messaging_notification_scopes[scope.to_s] = true
        end

        def disable_scope(scope)
          self.messaging_notification_scopes ||= {}
          self.messaging_notification_scopes[scope.to_s] = false
        end

        # Available scopes for selection
        def available_scopes
          Decidim::Volunteering::Messaging::Message.scopes.keys.map do |scope|
            { key: scope, label: I18n.t("decidim.volunteering.messaging.scopes.#{scope}") }
          end
        end

        # Available digest frequencies
        def available_digest_frequencies
          [
            { key: "immediate", label: I18n.t("decidim.volunteering.messaging.digest_frequencies.immediate") },
            { key: "daily", label: I18n.t("decidim.volunteering.messaging.digest_frequencies.daily") },
            { key: "weekly", label: I18n.t("decidim.volunteering.messaging.digest_frequencies.weekly") },
            { key: "never", label: I18n.t("decidim.volunteering.messaging.digest_frequencies.never") }
          ]
        end
      end
    end
  end
end
