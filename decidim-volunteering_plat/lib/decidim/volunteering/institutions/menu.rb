# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Menu
        def self.register_institution_menu!
          Decidim.menu :admin_institution_menu do |menu|
            menu.add_item :institution_data,
                          I18n.t("institution_data", scope: "decidim.admin.menu.institution_submenu"),
                          decidim_admin_volunteering_institutions.institution_path(params[:id]),
                          position: 1,
                          icon_name: "information-line",
                          active: is_active_link?(decidim_admin_volunteering_institutions.institution_path(params[:id]), :exclusive)

            menu.add_item :edit_institution,
                          I18n.t("edit_institution", scope: "decidim.admin.menu.institution_submenu"),
                          decidim_admin_volunteering_institutions.edit_institution_path(params[:id]),
                          position: 2,
                          icon_name: "pencil-line",
                          active: is_active_link?(decidim_admin_volunteering_institutions.edit_institution_path(params[:id]), :exclusive)

            menu.add_item :coordinators,
                          I18n.t("coordinators", scope: "decidim.admin.menu.institution_submenu"),
                          decidim_admin_volunteering_institutions.coordinators_institution_path(params[:id]),
                          position: 3,
                          icon_name: "team-line",
                          active: is_active_link?(decidim_admin_volunteering_institutions.coordinators_institution_path(params[:id]), :exclusive)
          end
        end
      end
    end
  end
end
