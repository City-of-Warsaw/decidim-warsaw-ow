# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class PopulateInstitutionForm < Decidim::Command
          def initialize(form, institution)
            @form = form
            @institution = institution
          end

          def call
            populate_social_media_fields!
            broadcast(:ok)
          end

          private

          attr_reader :form, :institution

          def populate_social_media_fields!
            labels, urls = Decidim::Volunteering::Institutions::Admin::SocialMediaConverter.hash_to_form_arrays(institution.social_media)
            
            form.social_media_labels = labels
            form.social_media_urls = urls
          end
        end
      end
    end
  end
end
