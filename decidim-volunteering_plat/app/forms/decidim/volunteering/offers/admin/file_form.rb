# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class FileForm < Decidim::Form
          include ApplicationHelper
          include Decidim::HasUploadValidations
          include OfferRepositoryTargetGroupForm

          attribute :name, String
          attribute :decidim_volunteering_catalog_id, Integer
          attribute :offer_file
          attribute :hidden_offer_file

          validates :name, presence: true
          validates :offer_file, presence: true, unless: ->(form) { form.persisted? }
          validates :offer_file, passthru: { to: Decidim::Volunteering::Offers::OfferFile }
          validates :share, presence: true, unless: :share_inherited_from_catalog?

          validate :hidden_offer_file_validation, unless: ->(form) { form.persisted? }

          def map_model(model)
            self.name = model.name
            self.decidim_volunteering_catalog_id = model.catalog&.id
            map_share_from_model(model)
            self.offer_file = model.offer_file if model.offer_file.attached?
          end

          def hidden_offer_file_validation
            errors.add(:hidden_offer_file, :blank) if offer_file.blank?
          end

          def share_inherited_from_catalog?
            decidim_volunteering_catalog_id.present?
          end
        end
      end
    end
  end
end
