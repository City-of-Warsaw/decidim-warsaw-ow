# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # This class holds a Form for offer extra benefits
        class BenefitForm < Decidim::Form
          include TranslatableAttributes

          attribute :deleted, Boolean, default: false

          translatable_attribute :title, String

          validates :title, translatable_presence: true, unless: :deleted

          def to_param
            return id if id.present?

            "offer-extra-benefit-id"
          end
        end
      end
    end
  end
end
