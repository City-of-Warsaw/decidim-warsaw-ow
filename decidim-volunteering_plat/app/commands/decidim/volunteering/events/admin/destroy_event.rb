# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        class DestroyEvent < Decidim::Command

          def initialize(event, current_user)
            @event = event
            @current_user = current_user
          end

          def call
            broadcast(:invalid) unless event.user == current_user

            destroy_event!

            broadcast(:ok)
          end

          attr_reader :event, :current_user

          private

          def destroy_event!
            Decidim.traceability.perform_action!(:delete, event, current_user) do
              event.destroy!
            end
          end
        end
      end
    end
  end
end
