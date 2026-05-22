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
            share_data = {
              share: @form.share,
              position_ids: @form.position_ids,
              task_team_ids: @form.task_team_ids
            }
            {
              name: form.name,
              share: share_data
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