module Decidim
  module Volunteering
    module Offers
      module Positions
        module Admin
          class DeletePosition < Decidim::Command
            def initialize(position, offer)
              @position = position
              @offer = offer
            end

            def call
              Decidim.traceability.perform_action!(:delete, @position, current_user, extra_log_attributes) do
                @position.destroy
              end

              broadcast(:ok)
            end

            private

            attr_reader :offer, :position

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
end
