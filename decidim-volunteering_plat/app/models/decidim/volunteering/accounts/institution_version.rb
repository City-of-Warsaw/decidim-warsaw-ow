# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      class InstitutionVersion < PaperTrail::Version
        self.table_name = "decidim_volunteering_institution_versions"
        self.sequence_name = "institution_versions_id_seq"
      end
    end
  end
end
