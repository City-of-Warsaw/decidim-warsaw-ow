# frozen_string_literal: true

module Decidim
  module Volunteering
    module Partners
      module AdminLog
        class PartnerOrganizationPresenter < Decidim::Log::BasePresenter

          private

          def action_string
            case action
            when "create", "delete", "update"
              "decidim.volunteering.partners.admin_log.partner_organization.#{action}"
            else
              super
            end
          end
        end
      end
    end
  end
end
