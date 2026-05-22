module Decidim
  module Volunteering
    module Offers
      module Positions
        module Admin
          class BulkDeletePositionFromOfferApplications < Decidim::Command
            def initialize(offer, user, position, application_ids)
              @offer = offer
              @user = user
              @position = position
              @application_ids = application_ids
            end

            def call
              return broadcast(:invalid, :position_not_found) unless @position

              transaction do
                applications = Decidim::Volunteering::Offers::OfferApplication.where(id: @application_ids)
                return broadcast(:invalid, :application_not_found) unless applications.length > 0

                applications.each do |application|
                  next unless application.positions.include?(@position)

                  Decidim.traceability.perform_action!(:delete, @position, @user, extra_log_attributes) do
                    application.positions.delete(@position)
                    application.save!
                    send_user_removed_notification(application)
                  end
                end

                broadcast(:ok, applications)
              end
            end

            def send_user_removed_notification(application)
              # IMPORTANT: Use offer as resource (not position) to avoid cascade deletion
              Decidim::EventsManager.publish(
                event: "decidim.events.volunteering.offers.position_removed",
                event_class: Decidim::Volunteering::Offers::Admin::Offers::RemoveUserFromPositionEvent,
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

            def extra_log_attributes
              {
                offer: {
                  id: @offer.id,
                  title: @offer.title
                }
              }
            end
          end
        end
      end
    end
  end
end