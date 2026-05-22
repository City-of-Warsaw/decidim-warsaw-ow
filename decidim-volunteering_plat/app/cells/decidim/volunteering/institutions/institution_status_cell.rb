# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      class InstitutionStatusCell < StatusCell

        protected

        def content
          return t("confirmed", scope: "activemodel.attributes.institution.status_options") if model.status_requires_cyclic_validation? && current_user.organizer?

          t(model.status, scope: "activemodel.attributes.institution.status_options")
        end

        def icon_name

          return :ongoing if model.status_new?

          return "circle-checkmark" if model.status_confirmed? || (model.status_requires_cyclic_validation? && current_user.organizer?)

          return :time if model.status_rejected?

          return :trash if model.status_deleted?

          :verify if warning?
        end

        def success?
          model.status_confirmed? || (model.status_requires_cyclic_validation? && current_user.organizer?)
        end

        def warning?
          statuses = [Enums::InstitutionStatus::REJECTED, Enums::InstitutionStatus::REQUIRES_VALIDATION]
          statuses << Enums::InstitutionStatus::REQUIRES_CYCLIC_VALIDATION if current_user.admin?
          statuses.include?(model.status)
        end
      end
    end
  end
end
