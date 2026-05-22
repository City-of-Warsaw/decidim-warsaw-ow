# frozen_string_literal: true

module Decidim
  module Volunteering
    module Messaging
      # Service to build redirect URLs for viewing messages based on user role and message scope.
      # Handles navigation to the appropriate message detail page for volunteers, organizers, and partners.
      class MessageRedirectUrlBuilder
        include Decidim::Volunteering::Offers::Engine.routes.url_helpers
        include Decidim::Volunteering::Accounts::Engine.routes.url_helpers
        include Decidim::Volunteering::Events::Engine.routes.url_helpers

        attr_reader :message, :user, :organization

        def initialize(message:, user:)
          @message = message
          @user = user
          @organization = message.organization
        end

        # Returns the URL to view the message based on user role and message scope
        # @return [String, nil] the URL to redirect to, or nil if no valid URL can be built
        def call
          return nil unless message && user

          case message.scope
          when "offer"
            build_offer_message_url
          when "event"
            build_partner_event_message_url
          when "offer_event"
            build_offer_event_message_url
          when "task_team"
            build_task_team_message_url
          else
            nil
          end
        rescue => e
          Rails.logger.error "[MessageRedirectUrlBuilder] Error: #{e.message}\n#{e.backtrace.join("\n")}"
          nil
        end

        private

        # Builds URL for offer-scoped messages
        # Volunteers -> "Moje wolontariaty" section
        # Organizers -> CMS offer management panel
        def build_offer_message_url
          return nil unless message.scope_id.present?

          offer = Decidim::Volunteering::Offer.find_by(id: message.scope_id)
          return nil unless offer

          if user_is_offer_organizer?(offer)
            # Organizer: redirect to CMS offer messages panel
            build_admin_offer_message_url(offer)
          elsif user_is_offer_volunteer?(offer)
            # Volunteer: redirect to "Moje wolontariaty" messages section
            application = find_user_offer_application(offer)
            return nil unless application

            build_volunteer_message_url(application)
          end
        end

        # Builds URL for partner event messages (standalone events, not offer events)
        # Volunteers -> "Moje wydarzenia" section
        # Partners -> CMS event management panel
        def build_partner_event_message_url
          return nil unless message.scope_id.present?

          event = Decidim::Volunteering::Event.find_by(id: message.scope_id)
          return nil unless event

          if user_is_event_partner?(event)
            # Partner: redirect to CMS event messages panel
            build_admin_event_message_url(event)
          elsif user_is_event_participant?(event)
            # Volunteer/Organizer: redirect to "Moje wydarzenia" messages section
            # Organizers who participate in partner events also use this route
            build_volunteer_event_message_url
          end
        end

        # Builds URL for offer event messages (events within offers)
        # Similar routing as offer messages - uses offer application context
        def build_offer_event_message_url
          return nil unless message.scope_id.present?

          offer_event = Decidim::Volunteering::Offers::OfferEvent.find_by(id: message.scope_id)
          return nil unless offer_event

          offer = offer_event.offer
          return nil unless offer

          if user_is_offer_organizer?(offer)
            # Organizer: redirect to CMS offer messages panel
            build_admin_offer_message_url(offer)
          elsif user_is_offer_volunteer?(offer)
            # Volunteer: redirect to "Moje wolontariaty" messages section
            application = find_user_offer_application(offer)
            return nil unless application

            build_volunteer_message_url(application)
          end
        end

        # Builds URL for task team messages
        # Uses the same logic as offer messages since task teams belong to offers
        def build_task_team_message_url
          return nil unless message.scope_id.present?

          task_team = Decidim::Volunteering::Offers::OfferTaskTeam.find_by(id: message.scope_id)
          return nil unless task_team

          offer = task_team.offer
          return nil unless offer

          if user_is_offer_organizer?(offer)
            # Organizer: redirect to CMS offer messages panel
            build_admin_offer_message_url(offer)
          elsif user_is_offer_volunteer?(offer)
            # Volunteer: redirect to "Moje wolontariaty" messages section
            application = find_user_offer_application(offer)
            return nil unless application

            build_volunteer_message_url(application)
          end
        end

        # Helper method to build full URL for admin offer messages
        def build_admin_offer_message_url(offer)
          Decidim::Volunteering::Offers::AdminEngine.routes.url_helpers
            .offer_message_url(offer, message, host: organization.host)
        end

        # Helper method to build full URL for volunteer messages in "Moje wolontariaty"
        def build_volunteer_message_url(application)
          Decidim::Volunteering::Accounts::Engine.routes.url_helpers
            .message_individual_user_applications_url(application.id, message.id, host: organization.host)
        end

        # Helper method to build full URL for admin event messages
        # Uses the global messages route for partner access to their event messages
        def build_admin_event_message_url(event)
          Decidim::Volunteering::Events::AdminEngine.routes.url_helpers
            .message_url(message, host: organization.host)
        end

        # Helper method to build full URL for volunteer event messages
        def build_volunteer_event_message_url
          Decidim::Volunteering::Events::Engine.routes.url_helpers
            .message_user_events_url(message.id, host: organization.host)
        end

        # Check if user is an organizer for the given offer
        def user_is_offer_organizer?(offer)
          return false unless user.organizer?
          return false unless user.institution.present?

          offer.decidim_volunteering_institution_id == user.institution.id
        end

        # Check if user is a volunteer for the given offer
        def user_is_offer_volunteer?(offer)
          return false unless user.volunteer?

          find_user_offer_application(offer).present?
        end

        # Check if user is a partner for the given event
        # Events are created by partners (user is the event creator)
        def user_is_event_partner?(event)
          return false unless user.partner?

          # Check if the user is the event creator/owner
          event.decidim_user_id == user.id
        end

        # Check if user is a participant of the event
        def user_is_event_participant?(event)
          event.applications.exists?(user: user)
        end

        # Find user's application for an offer
        def find_user_offer_application(offer)
          Decidim::Volunteering::Offers::OfferApplication.find_by(
            offer: offer,
            user: user
          )
        end
      end
    end
  end
end
