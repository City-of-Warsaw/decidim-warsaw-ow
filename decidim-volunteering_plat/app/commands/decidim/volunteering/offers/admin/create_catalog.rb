module Decidim
  module Volunteering
    module Offers
      module Admin
        class CreateCatalog < Decidim::Command
          def initialize(form, offer)
            @form = form
            @offer = offer
          end

          def call
            return broadcast(:invalid) if @form.invalid?

            Decidim.traceability.create!(
              Decidim::Volunteering::Offers::OfferCatalog,
              current_user,
              attributes,
              extra_log_attributes
            )

            broadcast(:ok, @offer)
          end

          def attributes
            {
              name: @form.name,
              share: @form.share_data_attributes,
              decidim_user_id: current_user.id,
              decidim_volunteering_offer_id: @offer.id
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
