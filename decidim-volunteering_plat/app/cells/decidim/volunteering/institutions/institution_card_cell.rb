# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      class InstitutionCardCell < Decidim::ViewModel

        include Decidim::VolunteeringPlat::DataFormattingHelper

        alias institution model

        def institution_path(institution)
          decidim_volunteering_institutions.institution_path(institution)
        end

        def institution_address
          "#{institution.full_street}, #{format_zip_code(institution.postal_code)} #{institution.city}"
        end
      end
    end
  end
end
