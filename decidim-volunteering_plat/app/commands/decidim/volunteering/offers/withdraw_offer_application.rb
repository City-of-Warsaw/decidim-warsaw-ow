# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class WithdrawOfferApplication < Decidim::Command

        def initialize(application)
          @application = application
          @offer = application.offer
        end

        def call
          remove_application!

          broadcast(:ok)
        end

        private

        def remove_application!
          Decidim.traceability.perform_action!(
            :delete,
            @application,
            current_user,
            extra_log_attributes
          ) do
            @application.update(application_status: "resignation")
            remove_positions
            remove_task_teams
            remove_tags
          end
        end

        def extra_log_attributes
          {
            offer: {
              id: @offer.id,
              title: @offer.title
            },
            volunteer: {
              id: @application.user.id,
              first_name: @application.first_name,
              last_name: @application.last_name,
            }
          }
        end

        def remove_positions
          @application.positions.destroy_all
        end

        def remove_task_teams
          @application.user.task_teams_for(@application.offer).destroy_all
        end

        def remove_tags
          @application.offer_tags.destroy_all
        end
      end
    end
  end
end
