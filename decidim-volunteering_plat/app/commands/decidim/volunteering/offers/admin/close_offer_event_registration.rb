# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class CloseOfferEventRegistration < Decidim::Command
          def initialize(offer_event, user)
            @offer_event = offer_event
            @user = user
          end

          def call
            return broadcast(:invalid) unless valid?

            transaction do
              close_registration
            end

            broadcast(:ok)
          rescue StandardError => e
            broadcast(:invalid, e.message)
          end

          private

          attr_reader :offer_event, :user

          def valid?
            return false unless offer_event
            return false unless user
            return false unless can_close_registration?
            
            true
          end

          def can_close_registration?
            # Check if the user can close registration for the offer event
            return false unless offer_event.open_for_registration?
            
            # Check if the user has permission to close registration
            permission_action = Decidim::PermissionAction.new(
              scope: :admin,
              action: :close_registration,
              subject: :offer_event
            )
            
            permission = Decidim::Volunteering::Offers::Admin::Permissions.new(
              user,
              permission_action,
              offer: offer_event.offer, offer_event:
            )
            
            permission.permissions.allowed?
          end

          def can_manage_offer?
            # Check if the user can manage the offer
            offer = offer_event.offer
            
            # Admin can manage all offers
            return true if user.admin?
            
            # Organizer can manage offers they created
            return true if user.roles.include?("vplat_organizer")
            
            # Check if the offer belongs to the user's institution
            offer.institution == user.institution
          end

          def close_registration
            Decidim.traceability.update!(
              offer_event,
              user,
              { sign_up_end_date: Time.current - 1.minute },
              extra: {
                action: :close_registration,
                closed_at: Time.current
              }
            )
          end
        end
      end
    end
  end
end
