# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class Menu
        def self.register_menu!
          Decidim.menu :admin_menu_modules do |menu|
            menu.add_item :offers,
                          I18n.t("menu.offers", scope: "decidim.admin"),
                          decidim_admin_volunteering_offers.offers_path,
                          ow_icon_name: "menu-offers",
                          position: 10,
                          active: is_active_link?(decidim_admin_volunteering_offers.offers_path),
                          if: Decidim::Volunteering::Offers::Admin::Permissions.admin_menu_entry_allowed?(current_user, :enter, :volunteering_offers)
            menu.add_item :offers,
                          I18n.t("menu.offers_verification", scope: "decidim.admin"),
                          decidim_admin_volunteering_offers.offer_verifications_path,
                          ow_icon_name: "menu-offers-verification",
                          position: 15,
                          active: is_active_link?(decidim_admin_volunteering_offers.offer_verifications_path),
                          if: Decidim::Volunteering::Offers::Admin::Permissions.admin_menu_entry_allowed?(current_user, :manage, :offers_verification)
          end
        end

        def self.register_offer_menu!
          Decidim.menu :admin_offer_menu do |menu|
            # main_offer returns parent offer if current offer is a revision,
            # otherwise returns the current offer. Used for submenu links
            # that should always reference the main offer (not the revision).
            main_offer = offer.parent_offer.presence || offer

            menu.add_item :offer_details,
                          I18n.t("offer_details", scope: "decidim.admin.menu.offer_submenu"),
                          decidim_admin_volunteering_offers.details_offer_path(offer),
                          position: 0,
                          ow_icon_name: "menu-offer-details",
                          if: !offer.status_draft?
            menu.add_item :edit_offer,
                          I18n.t("edit_offer", scope: "decidim.admin.menu.offer_submenu"),
                          decidim_admin_volunteering_offers.edit_offer_path(offer),
                          position: 1,
                          active: is_active_link?(decidim_admin_volunteering_offers.edit_offer_path(offer), :inclusive),
                          ow_icon_name: "menu-offer-edit"
            menu.add_item :individual_applications,
                          I18n.t("user_applications", scope: "decidim.admin.menu.offer_submenu"),
                          decidim_admin_volunteering_offers.offer_individual_applications_path(main_offer),
                          position: 2,
                          active: is_active_link?(decidim_admin_volunteering_offers.offer_individual_applications_path(main_offer), :inclusive),
                          ow_icon_name: "menu-applications",
                          if: main_offer.individual_offer? && main_offer.registration_method_decidim_form? && !main_offer.status_draft?
            menu.add_item :group_applications,
                          I18n.t("group_applications", scope: "decidim.admin.menu.offer_submenu"),
                          decidim_admin_volunteering_offers.offer_group_applications_path(main_offer),
                          position: 3,
                          active: is_active_link?(decidim_admin_volunteering_offers.offer_group_applications_path(main_offer), :inclusive),
                          ow_icon_name: "menu-applications",
                          if: main_offer.group_offer? && main_offer.registration_method_decidim_form? && !main_offer.status_draft?
            menu.add_item :accepted_volunteers,
                          I18n.t("accepted_volunteers", scope: "decidim.admin.menu.offer_submenu"),
                          decidim_admin_volunteering_offers.offer_accepted_volunteers_path(main_offer),
                          position: 4,
                          active: is_active_link?(decidim_admin_volunteering_offers.offer_accepted_volunteers_path(main_offer), :inclusive),
                          ow_icon_name: "menu-accepted-volunteers",
                          if: main_offer.individual_offer? && main_offer.registration_method_decidim_form? && !main_offer.status_draft?
            menu.add_item :tags,
                          I18n.t("tags", scope: "decidim.admin.menu.offer_submenu"),
                          decidim_admin_volunteering_offers.offer_tags_path(main_offer),
                          position: 5,
                          active: is_active_link?(decidim_admin_volunteering_offers.offer_tags_path(main_offer), :inclusive),
                          ow_icon_name: "menu-tags",
                          if: main_offer.individual_offer? && main_offer.registration_method_decidim_form? && !main_offer.status_draft?
            menu.add_item :positions,
                          I18n.t("positions", scope: "decidim.admin.menu.offer_submenu"),
                          decidim_admin_volunteering_offers.offer_positions_path(main_offer),
                          position: 6,
                          active: is_active_link?(decidim_admin_volunteering_offers.offer_positions_path(main_offer), :inclusive),
                          ow_icon_name: "menu-positions",
                          if: main_offer.individual_offer? && main_offer.registration_method_decidim_form? && !main_offer.status_draft?
            menu.add_item :messages,
                          I18n.t("messages", scope: "decidim.admin.menu.offer_submenu"),
                          decidim_admin_volunteering_offers.offer_messages_path(main_offer),
                          position: 7,
                          active: is_active_link?(decidim_admin_volunteering_offers.offer_messages_path(main_offer), :inclusive),
                          ow_icon_name: "menu-messages",
                          if: main_offer.individual_offer? && main_offer.registration_method_decidim_form? && !main_offer.status_draft? && current_user.organizer? && main_offer.institution == current_user.institution
            menu.add_item :offer_events,
                          I18n.t("offer_events", scope: "decidim.admin.menu.offer_submenu"),
                          decidim_admin_volunteering_offers.offer_offer_events_path(main_offer),
                          position: 8,
                          active: is_active_link?(decidim_admin_volunteering_offers.offer_offer_events_path(main_offer), :inclusive),
                          ow_icon_name: "menu-offer-events",
                          if: main_offer.individual_offer? && main_offer.registration_method_decidim_form? && !main_offer.status_draft? && main_offer.modules.include?("calendars")
            menu.add_item :task_teams,
                          I18n.t("task_teams", scope: "decidim.admin.menu.offer_submenu"),
                          decidim_admin_volunteering_offers.offer_task_teams_path(main_offer),
                          position: 9,
                          active: is_active_link?(decidim_admin_volunteering_offers.offer_task_teams_path(main_offer), :inclusive),
                          ow_icon_name: "menu-task-teams",
                          if: main_offer.individual_offer? && main_offer.registration_method_decidim_form? && !main_offer.status_draft? && main_offer.modules.include?("task_teams")
            menu.add_item :work_cards,
                          I18n.t("work_cards", scope: "decidim.admin.menu.offer_submenu"),
                          decidim_admin_volunteering_offers.offer_work_cards_path(main_offer),
                          position: 10,
                          active: is_active_link?(decidim_admin_volunteering_offers.offer_work_cards_path(main_offer), :inclusive),
                          ow_icon_name: "menu-work-cards",
                          if: main_offer.individual_offer? && main_offer.registration_method_decidim_form? && !main_offer.status_draft? && main_offer.modules.include?("work_card")
            menu.add_item :offer_catalogs_and_files,
                          I18n.t("offer_catalogs_and_files", scope: "decidim.admin.menu.offer_submenu"),
                          decidim_admin_volunteering_offers.offer_catalogs_path(main_offer),
                          position: 11,
                          active: is_active_link?(decidim_admin_volunteering_offers.offer_catalogs_path(main_offer)) || is_active_link?(
                            decidim_admin_volunteering_offers.offer_files_path(main_offer), :exclusive
                          ),
                          ow_icon_name: "menu-catalogs-and-files",
                          if: main_offer.individual_offer? && main_offer.registration_method_decidim_form? && !main_offer.status_draft? && main_offer.modules.include?("document_register")
            menu.add_item :document_generator,
                          I18n.t("document_generator", scope: "decidim.admin.menu.offer_submenu"),
                          decidim_admin_volunteering_offers.offer_offer_document_generator_path(offer_id: main_offer.id),
                          position: 12,
                          active: is_active_link?(decidim_admin_volunteering_offers.offer_offer_document_generator_path(offer_id: main_offer.id), :inclusive),
                          ow_icon_name: "menu-documents-generator",
                          if: main_offer.individual_offer? && main_offer.registration_method_decidim_form? && !main_offer.status_draft? && main_offer.modules.include?("document_generator") &&
                            (current_user.admin? || (current_user.organizer? && current_user.institution == main_offer.institution))
            menu.add_item :functionalities,
                          I18n.t("functionalities", scope: "decidim.admin.menu.offer_submenu"),
                          decidim_admin_volunteering_offers.offer_functionalities_path(main_offer),
                          position: 13,
                          ow_icon_name: "menu-functionalities",
                          if: main_offer.individual_offer? && main_offer.registration_method_decidim_form? && !main_offer.status_draft? && (current_user.admin? || (current_user.organizer? && main_offer.institution == current_user.institution))
            menu.add_item :surveys,
                          I18n.t("surveys", scope: "decidim.admin.menu.offer_submenu"),
                          decidim_admin_volunteering_offers.offer_surveys_path(main_offer),
                          position: 14,
                          active: is_active_link?(decidim_admin_volunteering_offers.offer_surveys_path(main_offer), :inclusive),
                          icon_name: "survey-line",
                          if: main_offer.individual_offer? && main_offer.registration_method_decidim_form? && !main_offer.status_draft? && (current_user.admin? || (current_user.organizer? && main_offer.institution == current_user.institution))
          end
        end
      end
    end
  end
end
