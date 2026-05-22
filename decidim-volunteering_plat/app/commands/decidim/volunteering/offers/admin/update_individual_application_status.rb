# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class UpdateIndividualApplicationStatus < Decidim::Command

          def initialize(application, status, user)
            @application = application
            @status = status
            @user = user
          end

          def call
            transaction do
              clear_positions if @status == OfferApplication::ApplicationStatusType::REJECTED
              clear_task_teams if @status != OfferApplication::ApplicationStatusType::ACCEPTED
              update_status
              notify_user
            end

            broadcast(:ok)
          end

          private

          def clear_positions
            @application.positions.destroy_all
          end

          def clear_task_teams
            @application.user.task_teams_for(@application.offer).destroy_all
          end

          def notify_user
            # Notify volunteer about status change

            if @previous_status != @status
              Decidim::EventsManager.publish(
                event: "decidim.events.volunteering.offers.volunteer_status_update",
                event_class: Decidim::Volunteering::Offers::Admin::Offers::VolunteerStatusUpdateEvent,
                resource: @application,
                affected_users: [@application.user],
                extra: {
                  offer_id: @application.offer.id
                }
              )
            end
          end

          def update_status
            @previous_status = @application.application_status
            @application.update(application_status: @status)
          end
        end
      end
    end
  end
end
