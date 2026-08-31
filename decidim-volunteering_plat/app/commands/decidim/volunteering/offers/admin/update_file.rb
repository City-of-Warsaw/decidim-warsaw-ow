module Decidim
  module Volunteering
    module Offers
      module Admin
        class UpdateFile < Decidim::Commands::UpdateResource
          fetch_form_attributes :name, :decidim_volunteering_catalog_id, :share, :offer_file

          private

          attr_reader :form, :file, :offer, :current_user

          def attributes
            attrs = super
            attrs[:share] = form.share_data_attributes
            # Only include offer_file if a new file is uploaded
            attrs.delete(:offer_file) if form.offer_file.blank?
            attrs
          end

          def extra_params
            {
              offer: {
                id: resource.offer.id,
                title: resource.offer.title
              }
            }
          end
        end
      end
    end
  end
end
