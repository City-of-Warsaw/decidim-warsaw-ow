# frozen_string_literal: true

module Decidim
  module Bulletin
    module Admin
      module ListSubscriptions
        # A command with all the business logic to create a new subscription to a bulletin list
        class CreateListSubscriptionCommand < BaseListSubscriptionCommand
          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid and the subscription was created.
          # - :invalid if the form wasn't valid and we couldn't proceed.
          #
          # Returns nothing.
          def call
            return broadcast(:invalid) if form.invalid?

            create_subscription!
            broadcast(:ok)
          rescue StandardError => e
            form.errors.add(:base, e.message)
            broadcast(:invalid)
          end

          private

          def create_subscription!
            service = Decidim::Bulletin::BulletinListSubscriptionService.new

            if form.user_type == "existing_user_option"
              service.subscribe_user_to_list(form.user, list)
            else
              service.subscribe_anonymous_user_to_list(
                form.email,
                true, # Admin-created subscriptions auto-accept GDPR
                list
              )
            end
          end
        end
      end
    end
  end
end
