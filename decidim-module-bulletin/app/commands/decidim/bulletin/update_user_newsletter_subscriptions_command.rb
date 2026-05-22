# frozen_string_literal: true

module Decidim
  module Bulletin
    class UpdateUserNewsletterSubscriptionsCommand < Decidim::Command
      ROLE_LIST_NAMES = {
        "vplat_volunteer" => "Lista Wolontariuszy",
        "vplat_organizer" => "Lista Koordynatorów Organizacji",
        "vplat_partner"   => "Lista Partnerów"
      }.freeze

      def initialize(form, user)
        @form = form
        @user = user
      end

      def call
        return broadcast(:invalid) if form.invalid?

        transaction do
          update_consent_record
          sync_bulletin_list_subscription
        end

        broadcast(:ok)
      end

      private

      attr_reader :form, :user

      def update_consent_record
        additional_data = user.additional_data
        return unless additional_data

        current_consents = additional_data.given_consents.presence || {}
        key = newsletter_consent_key(additional_data)

        if form.newsletter_consent
          # Record timestamp of consent being granted
          current_consents[key] = Time.zone.now.to_i
        else
          # Wipe the consent timestamp to indicate withdrawal
          current_consents[key] = nil
        end

        additional_data.update!(given_consents: current_consents)
      end

      # Returns the given_consents key that drives newsletter subscription.
      # Adults use "rodo"; minors have a separate guardian-granted newsletter
      # consent stored under "rodo_2_non_adult".
      def newsletter_consent_key(additional_data)
        return "rodo" if additional_data.is_adult

        "rodo_2_non_adult"
      end

      def sync_bulletin_list_subscription
        service = Decidim::Bulletin::BulletinListSubscriptionService.new

        if form.newsletter_consent
          subscribe_to_role_list(service)
        else
          unsubscribe_from_all_lists
        end
      rescue StandardError => e
        # Bulletin list sync failure must not block the consent update
        Rails.logger.error "Failed to sync bulletin list subscription for user #{user.id}: #{e.message}"
      end

      # On opt-in: subscribe to the role-based list for the user's primary role.
      def subscribe_to_role_list(service)
        list_name = ROLE_LIST_NAMES[user.roles.first]
        if list_name.nil?
          Rails.logger.warn "No bulletin list configured for role '#{user.roles.first}' (user #{user.id})."
          return
        end

        list = find_list_by_name(list_name)
        if list.nil?
          Rails.logger.warn "Bulletin list '#{list_name}' not found for organization #{user.organization.id}. " \
                            "Consent record updated but list subscription not synced."
          return
        end

        service.subscribe_user_to_list(user, list)
        Rails.logger.info "User #{user.id} subscribed to bulletin list '#{list_name}' via profile update"
      end

      # On opt-out: unsubscribe the user from every list they are currently on,
      # including lists where they were added manually by an admin.
      # We look up subscriptions directly by user_id to avoid a fragile email-based
      # lookup that would silently fail if the user changed their email address.
      def unsubscribe_from_all_lists
        subscriptions = Decidim::Bulletin::ListSubscription
                        .joins(:bulletin_list)
                        .where(
                          user_id: user.id,
                          unsubscribed_at: nil,
                          decidim_bulletin_lists: { decidim_organization_id: user.organization.id }
                        )

        return if subscriptions.empty?

        subscriptions.each do |subscription|
          subscription.update!(unsubscribed_at: Time.zone.now)
          Rails.logger.info "User #{user.id} unsubscribed from bulletin list '#{subscription.bulletin_list.name}' via profile update"
        end
      end

      def find_list_by_name(name)
        Decidim::Bulletin::List.find_by(
          name: name,
          decidim_organization_id: user.organization.id
        )
      end
    end
  end
end
