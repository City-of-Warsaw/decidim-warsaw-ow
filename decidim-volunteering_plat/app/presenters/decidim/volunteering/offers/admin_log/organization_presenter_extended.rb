# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module AdminLog
        # Presents list exports in the organization action log.
        module OrganizationPresenterExtended
          private

          def action_string
            case action
            when "export_offers"
              "decidim.admin_log.organization.export_offers"
            when "export_users"
              "decidim.admin_log.organization.export_users"
            when "export_institutions"
              "decidim.admin_log.organization.export_institutions"
            else
              super
            end
          end

          def i18n_params
            return super unless action == "export_offers"

            super.merge(list: exported_list_label)
          end

          def exported_list_label
            key = action_log.extra["list"].presence || "active"
            I18n.t(key, scope: "decidim.admin_log.organization.export_offers_lists", default: key)
          end
        end
      end
    end
  end
end
