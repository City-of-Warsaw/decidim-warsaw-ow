# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class Permissions < Decidim::DefaultPermissions

        def permissions

          return Decidim::Volunteering::Offers::Admin::Permissions.new(user, permission_action, context).permissions if permission_action.scope == :admin
          return permission_action if permission_action.subject != :offer

          can_register_to_group_offer?
          can_register_to_individual_offer?
          can_enter_offer?

          permission_action
        end

        private

        def offer
          @offer ||= context.fetch(:offer)
        end

        def can_enter_offer?
          return unless permission_action.action == :enter

          return allow! if user&.admin? || user&.organizer? && offer.institution == user&.institution

          # WUM-2855: only an active offer is public, as on the public offer lists. Draft, unverified (also after an edit
          # of a published offer), held, expired, archived and deleted offers stay hidden.
          toggle_allow(offer.status_active? &&
                       offer.visibility_start_date <= Time.zone.now && offer.visibility_end_date >= Time.zone.now)
        end

        def can_register_to_individual_offer?
          return unless [:enter_registration, :register].member?(permission_action.action) && offer.individual_offer?

          toggle_allow(user&.volunteer?)
        end

        def can_register_to_group_offer?
          return unless [:enter_registration, :register].member?(permission_action.action) && offer.group_offer?

          toggle_allow(user&.volunteer? || user.nil?)
        end
      end
    end
  end
end
