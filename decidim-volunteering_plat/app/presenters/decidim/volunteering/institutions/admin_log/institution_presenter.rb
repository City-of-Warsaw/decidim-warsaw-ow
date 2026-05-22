# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module AdminLog
        class InstitutionPresenter < Decidim::Log::BasePresenter

          def action_string
            case action
            when "archive", "approve", "cyclic_verification_required", "reset_countdown", "delete", "update", "remove_coordinator"
              "decidim.volunteering.institutions.admin_log.institution.#{action}"
            else
              super
            end
          end
        end
      end
    end
  end
end
