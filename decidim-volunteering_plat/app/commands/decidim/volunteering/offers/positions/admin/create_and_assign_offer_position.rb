# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Positions
        module Admin
          class CreateAndAssignOfferPosition < Decidim::Command
            include Decidim::Volunteering::Offers::VolunteerLimits

            def initialize(form, offer)
              @form = form
              @offer = offer
            end

            def call
              return broadcast(:invalid) if @form.invalid?

              skipped_count = 0
              assigned_count = 0
              
              transaction do
                create_position!
                skipped_count, assigned_count = assign_position_members!
              end

              if skipped_count > 0
                broadcast(:ok_with_skipped, @position, skipped_count, assigned_count)
              else
                broadcast(:ok, @position)
              end
            end

            private

            def create_position!
              @position = Decidim::Volunteering::Position.new(create_position_attributes)

              Decidim.traceability.perform_action!(:create, @position, @form.current_user, extra_log_attributes) do
                @position.save!
              end
            end

            def assign_position_members!
              skipped_count = 0
              assigned_count = 0
              
              @form.position_members.each do |application_id|
                application = Decidim::Volunteering::Offers::OfferApplication.find(application_id)
                
                # Check if adding this position would exceed the limit
                if application.positions.count >= MAX_POSITIONS_PER_VOLUNTEER
                  Rails.logger.warn "Skipping position assignment for application #{application.id}: max positions limit (#{MAX_POSITIONS_PER_VOLUNTEER}) reached"
                  skipped_count += 1
                  next
                end
                
                Decidim::Volunteering::Offers::OfferApplicationPosition.create!({
                                                                                  application:,
                                                                                  position: @position
                                                                                })
                send_user_added_notification(application)
                assigned_count += 1
              end
              
              [skipped_count, assigned_count]
            end

            def create_position_attributes
              {
                title: @form.title,
                description: @form.description,
                offer:
              }
            end

            def send_user_added_notification(application)
              # IMPORTANT: Use offer as resource (not position) to avoid cascade deletion
              Decidim::EventsManager.publish(
                event: "decidim.events.volunteering.offers.position_assigned",
                event_class: Decidim::Volunteering::Offers::Admin::Offers::AssignUserToPositionEvent,
                resource: offer,
                affected_users: [application.user],
                force_send: true,
                extra: {
                  position_id: @position.id,
                  position_title: @position.title,
                  offer_title: offer.title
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
