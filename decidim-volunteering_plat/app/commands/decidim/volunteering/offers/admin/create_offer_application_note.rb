module Decidim
  module Volunteering
    module Offers
      module Admin
        class CreateOfferApplicationNote < Decidim::Command
          def initialize(offer_application, form)
            @offer_application = offer_application
            @form = form
          end

          def call
            return broadcast(:invalid) if form.invalid?

            @new_note = create_note

            broadcast(:ok, @new_note)
          end

          private

          attr_reader :offer_application, :form

          def create_note
            Decidim.traceability.create!(Decidim::Volunteering::Offers::OfferApplicationNote, current_user, attributes)
          end

          def attributes
            {
              note: form.note,
              decidim_volunteering_offer_application_id: offer_application.id
            }
          end
        end
      end
    end
  end
end