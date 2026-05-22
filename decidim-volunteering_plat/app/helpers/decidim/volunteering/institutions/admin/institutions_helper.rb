# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        module InstitutionsHelper

          def institution_unconfirmed?(institution)
            [Enums::InstitutionStatus::NEW,
             Enums::InstitutionStatus::REQUIRES_VALIDATION,
             Enums::InstitutionStatus::REQUIRES_CYCLIC_VALIDATION,
             Enums::InstitutionStatus::REJECTED].member?(institution.status)
          end
        end
      end
    end
  end
end
