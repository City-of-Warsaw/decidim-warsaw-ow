# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Command to register a user for an event block
      class RegisterForEventBlock < Decidim::Command
        def initialize(event_block, application, user)
          @event_block = event_block
          @application = application
          @user = user
        end

        def call
          return broadcast(:invalid, I18n.t("decidim.volunteering.offers.admin.offer_event_registrations.commands.register_for_event_block.errors.missing_parameters")) unless valid_parameters?
          return broadcast(:invalid, I18n.t("decidim.volunteering.offers.admin.offer_event_registrations.commands.register_for_event_block.errors.registration_not_open")) unless registration_open?
          return broadcast(:invalid, I18n.t("decidim.volunteering.offers.admin.offer_event_registrations.commands.register_for_event_block.errors.already_registered")) if already_registered?
          return broadcast(:invalid, I18n.t("decidim.volunteering.offers.admin.offer_event_registrations.commands.register_for_event_block.errors.event_block_already_started")) if event_block.started?
          return broadcast(:invalid, I18n.t("decidim.volunteering.offers.admin.offer_event_registrations.commands.register_for_event_block.errors.capacity_full")) unless capacity_available?
          return broadcast(:invalid, I18n.t("decidim.volunteering.offers.admin.offer_event_registrations.commands.register_for_event_block.errors.access_denied")) unless authorized?
          return broadcast(:invalid, I18n.t("event_details.block_not_found", scope: "decidim.volunteering.offers.user_applications")) if @event_block.nil?

          transaction do
            @registration = create_registration!
            broadcast(:ok, @registration)
          end
        rescue StandardError => e
          Rails.logger.error "Error registering for event block: #{e.message}"
          broadcast(:invalid, I18n.t("decidim.volunteering.offers.admin.offer_event_registrations.commands.register_for_event_block.errors.general_error"))
        end

        private

        attr_reader :event_block, :application, :user, :registration

        def valid_parameters?
          event_block && application && user
        end

        def registration_open?
          event_block.registration_open?
        end

        def already_registered?
          # If there's an active registration, user is already registered
          active_reg = existing_active_registration
          
          if active_reg.present?
            return true
          end
          
          # If there's only a withdrawn registration, we can reactivate it, so user is not "already registered"
          false
        end

        def capacity_available?
          event_block.can_register?(user) && event_block.available_capacity > 0
        end

        def authorized?
          application_belongs_to_user? && block_belongs_to_offer?
        end

        def application_belongs_to_user?
          application.user == user
        end

        def block_belongs_to_offer?
          event_block.offer_event.offer == application.offer
        end

        def existing_registration
          @existing_registration ||= Decidim::Volunteering::Offers::OfferEventBlockRegistration
                                       .where(
                                         offer_event_block: event_block,
                                         offer_application: application
                                       )
                                       .first
        end

        def existing_active_registration
          @existing_active_registration ||= Decidim::Volunteering::Offers::OfferEventBlockRegistration
                                              .where(
                                                offer_event_block: event_block,
                                                offer_application: application,
                                                withdrawal_at: nil
                                              )
                                              .first
        end

        def create_registration!
          # Check if there's already a withdrawn registration we can reactivate
          if existing_registration && existing_registration.withdrawn?
            existing_registration.update!(withdrawal_at: nil, registered_at: Time.current)
            existing_registration
          else
            Decidim::Volunteering::Offers::OfferEventBlockRegistration.create!(
              offer_event_block: event_block,
              offer_application: application,
              registered_at: Time.current
            )
          end
        end
      end
    end
  end
end
