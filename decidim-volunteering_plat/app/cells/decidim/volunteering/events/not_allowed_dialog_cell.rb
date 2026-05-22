# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class NotAllowedDialogCell < Decidim::ViewModel

        def title
          return t("not_allowed_volunteer.title", scope: "activemodel.attributes.event") if model.organizer_event? && !current_user&.organizer?

          t("not_allowed_organizer.title", scope: "activemodel.attributes.event")
        end

        def message
          return t("not_allowed_volunteer.message", scope: "activemodel.attributes.event") if model.organizer_event? && !current_user&.organizer?

          t("not_allowed_organizer.message", scope: "activemodel.attributes.event")
        end
      end
    end
  end
end
