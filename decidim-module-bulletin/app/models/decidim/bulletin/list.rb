module Decidim
  module Bulletin
    class List < ApplicationRecord
      self.table_name = "decidim_bulletin_lists"

      include Decidim::Loggable

      belongs_to :organization, foreign_key: "decidim_organization_id", class_name: "Decidim::Organization"
      belongs_to :email_server,
                 class_name: "Decidim::Bulletin::EmailServer"

      # Default value for visible_to_roles
      attribute :visible_to_roles, :string, array: true, default: -> { [] }

      # Association to all subscriptions
      has_many :subscriptions,
               class_name: "Decidim::Bulletin::ListSubscription",
               foreign_key: "bulletin_list_id",
               dependent: :destroy

      # Association to active subscriptions only, check also confirmed_at
      # to ensure we only count confirmed subscriptions that are not unsubscribed
      # This is useful for counting active subscriptions without loading all records
      # and to avoid N+1 queries when displaying lists with subscription counts
      #
      has_many :active_subscriptions,
               -> { where(unsubscribed_at: nil).where.not(confirmed_at: nil) },
               class_name: "Decidim::Bulletin::ListSubscription",
               foreign_key: "bulletin_list_id"
      # Scope to preload active subscription counts to avoid N+1
      scope :with_active_subscription_counts, lambda {
        left_joins(:subscriptions)
          .group("decidim_bulletin_lists.id")
          .select("decidim_bulletin_lists.*, COUNT(CASE WHEN decidim_bulletin_list_subscriptions.unsubscribed_at IS NULL AND decidim_bulletin_list_subscriptions.confirmed_at IS NOT NULL THEN decidim_bulletin_list_subscriptions.id END) AS active_subscriptions_count")
      }

      # Scope to filter lists by user role
      scope :visible_for_role, lambda { |role|
        where("visible_to_roles = '{}' OR ? = ANY(visible_to_roles)", role)
      }

      # Use the preloaded count if available, otherwise query
      def active_subscriptions_count
        # If count was preloaded via with_active_subscription_counts scope
        if has_attribute?(:active_subscriptions_count)
          read_attribute(:active_subscriptions_count) || 0
        else
          # Fallback to query if not preloaded
          active_subscriptions.count
        end
      end

      # Check if the list is visible to a specific user based on their role
      def visible_to_user?(user)
        return true if visible_to_roles.blank? # Visible to all if no roles specified

        user_roles = user_roles_for(user)

        # Check if any of the user's roles are in the visible_to_roles array
        (user_roles & visible_to_roles).any?
      end

      # Get available roles for list visibility
      def self.available_roles
        %w(vplat_volunteer vplat_partner vplat_organizer)
      end

      def self.log_presenter_class_for(_log)
        Decidim::Bulletin::AdminLog::ListPresenter
      end

      private

      # Get the roles for a given user
      def user_roles_for(user)
        return ["anonymous_user"] if user.nil?

        roles = ["user"]
        roles << "private_user" if user.respond_to?(:private?) && user.private?
        roles << "public_user" if !user.respond_to?(:private?) || !user.private?
        roles << "verified_user" if user.respond_to?(:verified?) && user.verified?

        roles
      end
    end
  end
end
