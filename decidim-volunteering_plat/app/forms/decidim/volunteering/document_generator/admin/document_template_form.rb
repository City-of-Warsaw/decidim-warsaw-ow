# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Form for document template creation and editing
        class DocumentTemplateForm < Form
          include TranslatableAttributes

          translatable_attribute :name, String
          translatable_attribute :content, String
          attribute :template_type, String
          attribute :decidim_volunteering_offer_id, Integer

          validates :name, translatable_presence: true
          validates :content, translatable_presence: true

          def map_model(model)
            self.template_type = model.template_type
            self.decidim_volunteering_offer_id = model.decidim_volunteering_offer_id
          end

          def offers_for_select
            @offers_for_select ||= Decidim::Volunteering::Offer.where(organization: current_organization)
                                                               .published_offer
                                                               .order(:title)
                                                               .map { |offer| [translated_attribute(offer.title), offer.id] }
          end
        end
      end
    end
  end
end
