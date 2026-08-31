# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class CatalogForm < Decidim::Form
          include OfferRepositoryTargetGroupForm

          attribute :name, String

          validates :name, :share, presence: true

          def map_model(model)
            self.name = model.name
            map_share_from_model(model)
          end
        end
      end
    end
  end
end
