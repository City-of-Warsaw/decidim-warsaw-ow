module Decidim
  module Volunteering
    module Offers
      module Positions
        module Admin
          class AssignPositionToOfferApplication < Decidim::Command
            include Decidim::Volunteering::Offers::VolunteerLimits
            
            def initialize(offer, user, position, application_id)
              @offer = offer
              @user = user
              @position = position
              @application_id = application_id
            end

            def call
              return broadcast(:invalid, :position_not_found) unless @position

              transaction do
                application = Decidim::Volunteering::Offers::OfferApplication.find(@application_id)
                return broadcast(:invalid, :application_not_found) unless application

                return broadcast(:invalid, :position_already_assigned) if application.positions.include?(@position)

                # Check if adding this position would exceed the limit
                if application.positions.count >= MAX_POSITIONS_PER_VOLUNTEER
                  return broadcast(:invalid, :max_positions_exceeded)
                end

                application.positions << @position
                application.save!

                send_user_added_notification

                broadcast(:ok, application)
              end
            end

            def send_user_added_notification
              # IMPORTANT: Use offer as resource (not position) to avoid cascade deletion
              Decidim::EventsManager.publish(
                event: "decidim.events.volunteering.offers.position_assigned",
                event_class: Decidim::Volunteering::Offers::Admin::Offers::AssignUserToPositionEvent,
                resource: @offer,
                affected_users: [application.user],
                force_send: true,
                extra: {
                  position_id: @position.id,
                  position_title: @position.title,
                  offer_title: @offer.title
                }
              )
            end
          end
        end
      end
    end
  end
end
