# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Positions
        module Admin
          class RemovePositionAssignment < Decidim::Command

            def initialize(application, position, user)
              @application = application
              @offer = application.offer
              @position = position
              @user = user
            end

            def call

              return broadcast(:invalid) if position_assignment.blank?

              transaction do
                remove_assignment
                notify_user
              end
              broadcast(:ok)
            end

            private

            def remove_assignment
              position_assignment.destroy!
            end

            def notify_user
              Decidim::EventsManager.publish(
                event: "decidim.events.volunteering.offers.position_removed",
                event_class: Decidim::Volunteering::Offers::Admin::Offers::RemoveUserFromPositionEvent,
                resource: @position.offer,
                affected_users: [@application.user],
                force_send: true,
                extra: {
                  position_id: @position.id,
                  position_title: @position.title,
                  offer_title: @position.offer.title
                }
              )
            end

            def position_assignment
              @position_assignment ||= OfferApplicationPosition.find_by(position: @position, application: @application)
            end
          end
        end
      end
    end
  end
end
