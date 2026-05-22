# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Command to withdraw a user from an event block
      class WithdrawFromEventBlock < Decidim::Command
        def initialize(event_block, application, user)
          @event_block = event_block
          @application = application
          @user = user
        end

        def call
          return broadcast(:invalid, "Missing required parameters") unless valid_parameters?
          return broadcast(:invalid, "Not registered") unless registration_exists?
          return broadcast(:invalid, "Already withdrawn") if already_withdrawn?
          return broadcast(:invalid, I18n.t("decidim.volunteering.offers.admin.offer_event_registrations.commands.unregister_from_event_block.errors.event_block_already_started")) if event_block.started?
          return broadcast(:invalid, "Access denied") unless authorized?
          return broadcast(:invalid, t("event_details.block_not_found", scope: "decidim.volunteering.offers.user_applications")) if @event_block.nil?

          transaction do
            withdraw_registration!
            broadcast(:ok, @registration)
          end
        rescue StandardError => e
          broadcast(:invalid, e.message)
        end

        private

        attr_reader :event_block, :application, :user, :registration

        def valid_parameters?
          event_block && application && user
        end

        def registration_exists?
          existing_registration.present?
        end

        def already_withdrawn?
          existing_registration&.withdrawal_at.present?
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

        def withdraw_registration!
          @registration = existing_registration
          @registration.update!(withdrawal_at: Time.current)
        end
      end
    end
  end
end
