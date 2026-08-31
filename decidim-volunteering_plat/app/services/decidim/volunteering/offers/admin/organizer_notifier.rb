# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Sends organizer-facing offer status emails (approval, suspension, removal, reminders)
        # to every active coordinator account of the offer's institution, instead of the single
        # static institution.email field. That field is edited in the "additional information
        # about organizer" admin section and is independent from the accounts coordinators
        # actually log in with, so relying on it can silently misroute notifications.
        class OrganizerNotifier
          def self.notify(offer, mailer_method)
            institution = offer.institution
            organizers = institution.active_organizers

            if organizers.none?
              Rails.logger.warn(
                "[OrganizerNotifier] No active organizer accounts found for institution " \
                  "#{institution.id} (offer #{offer.id}), mailer=#{mailer_method}"
              )
              return
            end

            organizers.find_each do |organizer|
              Decidim::Volunteering::Offers::Admin::VerificationOfferMailer
                .public_send(mailer_method, organizer.user, offer)
                .deliver_later
            end
          end
        end
      end
    end
  end
end
