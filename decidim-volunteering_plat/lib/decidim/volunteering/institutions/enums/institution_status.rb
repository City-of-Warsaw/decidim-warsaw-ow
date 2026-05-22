# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Enums
        module InstitutionStatus

          CONFIRMED = "confirmed"

          DELETED = "deleted"

          DRAFT = "draft"

          NEW = "new"

          REJECTED = "rejected"

          REQUIRES_CYCLIC_VALIDATION = "requires_cyclic_validation"

          REQUIRES_VALIDATION = "requires_validation"

          def self.statuses
            [CONFIRMED, DELETED, DRAFT, NEW, REJECTED, REQUIRES_CYCLIC_VALIDATION, REQUIRES_VALIDATION]
          end
        end
      end
    end
  end
end
