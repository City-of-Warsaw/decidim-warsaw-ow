module Decidim
  module Volunteering
    module Offers
      module Admin
        class UpdateOfferApplicationNote < Decidim::Command
          def initialize(note, form)
            @note = note
            @form = form
          end

          def call
            return broadcast(:invalid) if form.invalid?

            @new_note = update_note

            broadcast(:ok, @new_note)
          end

          private

          attr_reader :note, :form

          def update_note
            Decidim.traceability.update!(note, current_user, attributes)
          end

          def attributes
            {
              note: form.note
            }
          end
        end
      end
    end
  end
end