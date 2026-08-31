module Decidim
  module Volunteering
    module Offers
      module Admin
        class UpdateCatalog < Decidim::Command
          def initialize(form, catalog, offer)
            @form = form
            @catalog = catalog
            @offer = offer
          end

          def call
            return broadcast(:invalid) if form.invalid?

            update_catalog

            broadcast(:ok, catalog)
          end

          private

          attr_reader :form, :catalog, :offer

          def update_catalog
            Decidim.traceability.update!(catalog, current_user, attributes, extra_log_attributes)
          end

          def attributes
            {
              name: form.name,
              share: form.share_data_attributes
            }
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