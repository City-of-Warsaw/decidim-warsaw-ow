module Decidim
  module Bulletin
    class BulletinListSubscriptionService
      def initialize
      end

      # Returns an array of lists available for a user based on their roles
      # @param user [Decidim::User] The user to check or nil for anonymous
      # @param organization [Decidim::Organization] The organization to scope lists to
      # @return [Array] Array of hashes containing list attributes and subscription status
      def lists_available_for_user(user = nil, organization: nil)
        # Fix: Scope lists by organization instead of loading ALL lists
        organization ||= user&.organization
        lists = organization ? Decidim::Bulletin::List.where(decidim_organization_id: organization.id) : Decidim::Bulletin::List.none
        
        # User can be nil for anonymous users
        # Filter lists based on user roles
        # Get user roles and filter lists accordingly
        user_roles = get_user_roles(user)
        available_lists = lists.select do |list|
          list.visible_to_roles.blank? || (list.visible_to_roles & user_roles).any?
        end

        # If user is provided, include subscription status
        if user
          user_subscriptions = Decidim::Bulletin::ListSubscription.where(
            user_id: user.id,
            unsubscribed_at: nil
          ).pluck(:bulletin_list_id)

          available_lists.map do |list|
            list_hash = list.attributes
            list_hash["subscribed"] = user_subscriptions.include?(list.id)
            list_hash
          end
        else
          # For anonymous users, just return list attributes
          available_lists.map(&:attributes)
        end
      end

      def subscribe_user_to_list(user, list)
        return unless user && list

        subscription = Decidim::Bulletin::ListSubscription.find_by(
          bulletin_list_id: list.id,
          email: user.email
        )
        
        # Get GDPR consent from user's given_consents JSON
        gdpr_consent = user_has_newsletter_consent?(user)
        
        if subscription
          subscription.user_id = user.id
          subscription.unsubscribed_at = nil
          subscription.gdpr_accepted = gdpr_consent
        else
          subscription = Decidim::Bulletin::ListSubscription.new(
            bulletin_list_id: list.id,
            user_id: user.id,
            email: user.email,
            gdpr_accepted: gdpr_consent,
            first_name: user&.additional_data&.first_name || "",
            last_name: user&.additional_data&.last_name || "",
            confirmed_at: Time.current
          )
        end
        subscription.save
      end

      def subscribe_anonymous_user_to_list(email, gdpr_accepted, list)
        return nil unless email && list && gdpr_accepted

        begin
          subscription = subscribe_email_to_list(email, gdpr_accepted, list)
          subscription
        rescue StandardError => e
          Rails.logger.error "Error subscribing anonymous user to bulletin list: #{e.message}"
          nil
        end
      end

      def unsubscribe_user_from_list(email, list)
        return false unless email && list

        subscription = Decidim::Bulletin::ListSubscription.find_by(
          bulletin_list_id: list.id,
          email:
        )

        return false unless subscription

        subscription.update(unsubscribed_at: Time.current)
      end

      def confirm_subscription(subscription)
        return false unless subscription
        return false if subscription.confirmed_at.present?
        subscription.confirmed_at = Time.current
        subscription.save
        true
      end

      private

      # Private helper method
      def subscribe_email_to_list(email, gdpr_accepted, list)
        subscription = Decidim::Bulletin::ListSubscription.find_by(
          bulletin_list_id: list.id,
          email: email.downcase
        )

        if subscription
          subscription.unsubscribed_at = nil
          subscription.gdpr_accepted = gdpr_accepted
        else
          subscription = Decidim::Bulletin::ListSubscription.new(
            bulletin_list_id: list.id,
            email: email.downcase,
            gdpr_accepted:
          )
        end

        subscription.save
        subscription
      end

      # Extract roles for a given user
      # @param user [Decidim::User] The user to extract roles from
      # @return [Array] Array of role strings
      def get_user_roles(user)
        return ["anonymous_user"] unless user
        return ["admin"] if user.admin?

        user.roles.map(&:downcase).uniq
      end

      # Check if user has newsletter consent in their given_consents JSON
      # @param user [Decidim::User] The user to check
      # @return [Boolean] true if user has granted newsletter consent
      def user_has_newsletter_consent?(user)
        return false unless user&.additional_data

        key = newsletter_consent_key(user.additional_data)
        user.additional_data.given_consents&.[](key).present?
      end

      # Returns the given_consents key that drives newsletter subscription.
      # Adults use "rodo"; minors have a separate guardian-granted newsletter
      # consent stored under "rodo_2_non_adult".
      # @param additional_data [Decidim::Volunteering::UserAdditionalData] User's additional data
      # @return [String] The consent key to check
      def newsletter_consent_key(additional_data)
        return "rodo" if additional_data.nil? || additional_data.is_adult

        "rodo_2_non_adult"
      end
    end
  end
end
