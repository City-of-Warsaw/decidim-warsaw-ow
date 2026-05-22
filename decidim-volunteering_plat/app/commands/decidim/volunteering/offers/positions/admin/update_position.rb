module Decidim
  module Volunteering
    module Offers
      module Positions
        module Admin
          class UpdatePosition < Decidim::Command
            include Decidim::Volunteering::Offers::VolunteerLimits
            
            def initialize(form, position)
              @form = form
              @position = position
              @offer = position.offer
            end

            def call
              return broadcast(:invalid) if form.invalid?

              Decidim.traceability.perform_action!(:update, @position, @form.current_user, extra_log_attributes) do
                transaction do
                  update_position
                  update_position_members
                end
              end

              broadcast(:ok)
            end

            private

            attr_reader :form, :position

            def update_position
              position.update!(
                title: form.title,
                description: form.description
              )
            end

            def update_position_members
              @position.offer_application_positions.where.not(decidim_volunteering_offer_application_id: form.position_members).each do |position|
                application = position.application
                position.destroy
                send_user_removed_notification(application)
              end

              form.position_members.each do |application_id|
                next if @position.offer_application_positions.exists?(decidim_volunteering_offer_application_id: application_id)

                application = Decidim::Volunteering::Offers::OfferApplication.find(application_id)
                
                # Check if adding this position would exceed the limit
                if application.positions.count >= MAX_POSITIONS_PER_VOLUNTEER
                  Rails.logger.warn "Skipping position assignment for application #{application.id}: max positions limit (#{MAX_POSITIONS_PER_VOLUNTEER}) reached"
                  next
                end
                
                Decidim::Volunteering::Offers::OfferApplicationPosition.create!({
                                                                                  application:,
                                                                                  position: @position
                                                                                })
                send_user_added_notification(application)
              end
            end

            def send_user_added_notification(application)
              # IMPORTANT: Use offer as resource (not position) to avoid cascade deletion
              Decidim::EventsManager.publish(
                event: "decidim.events.volunteering.offers.position_assigned",
                event_class: Decidim::Volunteering::Offers::Admin::Offers::AssignUserToPositionEvent,
                resource: @position.offer,
                affected_users: [application.user],
                force_send: true,
                extra: {
                  position_id: @position.id,
                  position_title: @position.title,
                  offer_title: @position.offer.title
                }
              )
            end

            def send_user_removed_notification(application)
              # IMPORTANT: Use offer as resource (not position) to avoid cascade deletion
              Decidim::EventsManager.publish(
                event: "decidim.events.volunteering.offers.position_removed",
                event_class: Decidim::Volunteering::Offers::Admin::Offers::RemoveUserFromPositionEvent,
                resource: @position.offer,
                affected_users: [application.user],
                force_send: true,
                extra: {
                  position_id: @position.id,
                  position_title: @position.title,
                  offer_title: @position.offer.title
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
