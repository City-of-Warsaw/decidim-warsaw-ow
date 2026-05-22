module Decidim
  module Bulletin
    class ListSubscription < ApplicationRecord
      self.table_name = "decidim_bulletin_list_subscriptions"

      belongs_to :bulletin_list, class_name: "Decidim::Bulletin::List"
      belongs_to :user, class_name: "Decidim::User", optional: true

      before_create :generate_unsubscribe_token
      before_create :generate_subscribe_token

      validates :unsubscribe_token, presence: true, uniqueness: true, on: :update

      # Get email from user if present, otherwise use stored email
      def display_email
        user&.email || email
      end

      def display_gdpr_accepted
        # If user exists, check their given_consents JSON with proper key for adults/minors
        if user&.additional_data
          key = newsletter_consent_key(user.additional_data)
          return user.additional_data.given_consents&.[](key).present?
        end
        
        # For external users (no account), use the gdpr_accepted field
        gdpr_accepted
      end

      def display_name
        return user.name if user.present?
        return "#{first_name} #{last_name}".strip if first_name.present? || last_name.present?

        email
      end

      def display_first_name
        if user.present?
          if user.respond_to?(:additional_data) && user.additional_data.present?
            return user.additional_data.first_name.presence || first_name if user.additional_data.respond_to?(:first_name)
          elsif user.respond_to?(:first_name)
            return user.first_name.presence || first_name
          end
        end
        first_name
      end

      def display_last_name
        if user.present?
          if user.respond_to?(:additional_data) && user.additional_data.present?
            return user.additional_data.last_name.presence || last_name if user.additional_data.respond_to?(:last_name)
          elsif user.respond_to?(:last_name)
            return user.last_name.presence || last_name
          end
        end
        last_name
      end

      def unsubscribe!
        update!(unsubscribed_at: Time.current)
      end

      def unsubscribed?
        unsubscribed_at.present?
      end

      private

      def generate_unsubscribe_token
        self.unsubscribe_token = SecureRandom.hex(32)
      end

      def generate_subscribe_token
        self.subscribe_token ||= SecureRandom.hex(32)
      end

      # Returns the given_consents key that drives newsletter subscription.
      # Adults use "rodo"; minors have a separate guardian-granted newsletter
      # consent stored under "rodo_2_non_adult".
      def newsletter_consent_key(additional_data)
        return "rodo" if additional_data.nil? || additional_data.is_adult

        "rodo_2_non_adult"
      end
    end
  end
end
