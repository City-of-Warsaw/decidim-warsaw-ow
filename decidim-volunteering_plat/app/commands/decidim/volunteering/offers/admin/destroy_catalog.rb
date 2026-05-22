module Decidim
  module Volunteering
    module Offers
      module Admin
        class DestroyCatalog < Decidim::Commands::DestroyResource
          def initialize(catalog, current_user)
            @catalog = catalog
            @offer = catalog.offer
            @current_user = current_user
          end

          def call
            destroy_catalog!
            broadcast(:ok)
          end

          attr_reader :catalog, :current_user

          private

          def destroy_catalog!
            Decidim.traceability.perform_action!(:delete, catalog, current_user, extra_log_attributes) do
              catalog.destroy!
            end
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
