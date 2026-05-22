# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # A command with all the business logic that updates a category.
        class UpdateCategory < Decidim::Command
          delegate :current_user, to: :form

          # Public: Initializes the command.
          #
          # form - A form object with the params.
          # offer - the offer to update.
          def initialize(form, category)
            @form = form
            @category = category
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid.
          # - :invalid if the form was not valid and we could not proceed.
          #
          # Returns nothing.
          def call
            return broadcast(:invalid) if form.invalid?

            update_category

            broadcast(:ok, category)
          end

          private

          attr_reader :form, :categoryu, :attachment, :gallery

          def update_category
            Decidim.traceability.update!(category, current_user, attributes)
          end

          def attributes
            {
              title: form.title
            }
          end
        end
      end
    end
  end
end
