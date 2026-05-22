# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class UpdateOfferEventStatus < Decidim::Command
          def initialize(offer_event, new_status, user)
            @offer_event = offer_event
            @offer = offer_event.offer
            @new_status = new_status
            @user = user
          end

          def call
            return broadcast(:invalid) unless valid?

            transaction do
              update_status!
            end

            broadcast(:ok, offer_event)
          end

          private

          attr_reader :offer_event, :new_status, :offer, :user

          def valid?
            return false unless offer_event
            return false unless user
            return false unless valid_status_transition?

            true
          end

          def valid_status_transition?
            valid_statuses = %w[upcoming in_progress finished]
            return false unless valid_statuses.include?(new_status)

            case offer_event.status
            when 'upcoming'
              %w[in_progress finished].include?(new_status)
            when 'in_progress'
              new_status == 'finished'
            when 'finished'
              false # Cannot change from finished
            else
              false
            end
          end

          def update_status!
            Decidim.traceability.update!(
              offer_event,
              user,
              { status: new_status },
              extra_log_attributes
            )
          end

          def extra_log_attributes
            {
              offer: {
                id: offer.id,
                title: offer.title
              }
            }
          end
        end
      end
    end
  end
end
