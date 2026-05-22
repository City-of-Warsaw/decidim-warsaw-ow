# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Form for generated document editing
        class GeneratedDocumentForm < Form
          include TranslatableAttributes

          translatable_attribute :custom_name, String
          attribute :valid_until, Date
          attribute :visible_to_volunteers, Boolean

          validates :custom_name, translatable_presence: true
          validate :valid_until_must_be_in_future, if: -> { valid_until.present? }

          def map_model(model)
            self.custom_name = model.custom_name
            self.valid_until = model.valid_until
            self.visible_to_volunteers = model.visible_to_volunteers
          end

          private

          def today
            Time.current.to_date
          end

          def valid_until_must_be_in_future
            return unless valid_until.present? && valid_until < Date.current

            errors.add(:valid_until, I18n.t("expiry_date_must_be_in_future", 
                                           scope: "decidim.volunteering.document_generator.document_generation.form.errors"))
          end
        end
      end
    end
  end
end
