# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # This class holds a Form for offer positions
        class AdditionalRequirementForm < Decidim::Form
          include TranslatableAttributes

          attribute :deleted, Boolean, default: false

          translatable_attribute :title, String
          # translatable_attribute :description, String

          validates :title, translatable_presence: true, unless: :deleted
          # validates :description, translatable_presence: true, unless: :deleted

          def to_param
            return id if id.present?

            "offer-additional-requirement-id"
          end
        end
      end
    end
  end
end
