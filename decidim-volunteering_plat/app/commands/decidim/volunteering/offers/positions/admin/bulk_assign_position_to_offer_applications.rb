module Decidim
  module Volunteering
    module Offers
      module Positions
        module Admin
          class BulkAssignPositionToOfferApplications < Decidim::Command
            include Decidim::Volunteering::Offers::VolunteerLimits
            
            def initialize(offer, user, position, application_ids)
              @offer = offer
              @user = user
              @position = position
              @application_ids = application_ids
            end

            def call
              return broadcast(:invalid, :position_not_found) unless @position

              skipped_count = 0
              assigned_count = 0
              
              transaction do
                applications = Decidim::Volunteering::Offers::OfferApplication.where(id: @application_ids)
                return broadcast(:invalid, :application_not_found) unless applications.length > 0

                applications.each do |application|
                  if application.positions.include?(@position)
                    next
                  end

                  # Check if adding this position would exceed the limit
                  if application.positions.count >= MAX_POSITIONS_PER_VOLUNTEER
                    Rails.logger.warn "Skipping position assignment for application #{application.id}: max positions limit (#{MAX_POSITIONS_PER_VOLUNTEER}) reached"
                    skipped_count += 1
                    next
                  end

                  application.positions << @position
                  application.save!
                  send_user_added_notification(application)
                  assigned_count += 1
                end

                if skipped_count > 0
                  broadcast(:ok_with_skipped, applications, skipped_count, assigned_count)
                else
                  broadcast(:ok, applications)
                end
              end
            end

            def send_user_added_notification(application)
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