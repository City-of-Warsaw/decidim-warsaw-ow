# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # A command with all the business logic that creates a new category.
        class CreateCategory < Decidim::Command
          # Public: Initializes the command.
          #
          # form - A form object with the params.
          def initialize(form)
            @form = form
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid.
          # - :invalid if the form was not valid and we could not proceed.
          #
          # Returns nothing.
          def call
            return broadcast(:invalid) if form.invalid?

            category = create_category

            if category.persisted?
              broadcast(:ok, category)
            else
              broadcast(:invalid, category)
            end
          end

          private

          attr_reader :form, :attachment

          def create_category
            category = Decidim::Volunteering::Offers::Category.new(attributes)
            category.save!

            category
          end

          def build_offer
            Decidim::Volunteering::Offer.new(attributes)
          end

          def attributes
            {
              title: form.title,
              organization: form.current_organization
            }
          end
        end
      end
    end
  end
end
