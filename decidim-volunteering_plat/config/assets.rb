# frozen_string_literal: true

# This file is located at `config/assets.rb` of your module.

# Define the base path of your module. Please note that `Rails.root` may not be
# used because we are not inside the Rails environment when this file is loaded.
base_path = File.expand_path("..", __dir__)

# Register an additional load path for webpack. All the assets within these
# directories will be available for inclusion within the Decidim assets. For
# example, if you have `app/packs/src/decidim/foo.js`, you can include that file
# in your JavaScript entrypoints (or other JavaScript files within Decidim)
# using `import "src/decidim/foo"` after you have registered the additional path
# as follows.
Decidim::Shakapacker.register_path("#{base_path}/app/packs")

# Register the entrypoints for your module. These entrypoints can be included
# within your application using `javascript_pack_tag` and if you include any
# SCSS files within the entrypoints, they become available for inclusion using
# `stylesheet_pack_tag`.
Decidim::Shakapacker.register_entrypoints(
  decidim_admin_officializations_account_edit: "#{base_path}/app/packs/entrypoints/admin/officializations/account_edit.js",
  decidim_admin_organization_announcement: "#{base_path}/app/packs/entrypoints/admin/organization/organization_announcement.js",
  decidim_volunteering_plat: "#{base_path}/app/packs/entrypoints/decidim_volunteering_plat.js",
  decidim_volunteering_mailer: "#{base_path}/app/packs/entrypoints/decidim_volunteering_mailer.js",
  decidim_volunteering_registration_volunteer: "#{base_path}/app/packs/entrypoints/decidim_volunteering_registration_volunteer.js",
  decidim_volunteering_registration_organizer: "#{base_path}/app/packs/entrypoints/decidim_volunteering_registration_organizer.js",
  decidim_volunteering_registration_join_organizer: "#{base_path}/app/packs/entrypoints/decidim_volunteering_registration_join_organizer.js",
  decidim_volunteering_migration_organizer: "#{base_path}/app/packs/entrypoints/decidim_volunteering_migration_organizer.js",
  decidim_volunteering_offer: "#{base_path}/app/packs/entrypoints/decidim_volunteering_offer.js",
  decidim_volunteering_account: "#{base_path}/app/packs/entrypoints/decidim_volunteering_account.js",
  decidim_volunteering_events_application: "#{base_path}/app/packs/entrypoints/decidim_volunteering_events_application.js",
  decidim_volunteering_events_participants: "#{base_path}/app/packs/entrypoints/decidim_volunteering_events_participants.js",
  decidim_volunteering_events_admin_participant_details: "#{base_path}/app/packs/entrypoints/decidim_volunteering_events_admin_participant_details.js",
  decidim_volunteering_offer_registration: "#{base_path}/app/packs/entrypoints/decidim_volunteering_offer_registration.js",
  decidim_volunteering_event_registration: "#{base_path}/app/packs/entrypoints/decidim_volunteering_event_registration.js",
  decidim_volunteering_offer_group_registration: "#{base_path}/app/packs/entrypoints/decidim_volunteering_offer_group_registration.js",
  decidim_volunteering_admin_offer_details: "#{base_path}/app/packs/entrypoints/decidim_volunteering_admin_offer_details.js",
  decidim_volunteering_admin_offer_event_form: "#{base_path}/app/packs/entrypoints/admin/offers/offer_event_form.js",
  decidim_volunteering_admin_offer_events: "#{base_path}/app/packs/entrypoints/admin/offers/offer_events.js",
  decidim_volunteering_admin_offer_survey: "#{base_path}/app/packs/entrypoints/admin/offers/offer_survey.js",
  decidim_volunteering_admin_offer_surveys: "#{base_path}/app/packs/entrypoints/admin/offers/offer_surveys.js",
  decidim_volunteering_admin_offer_position_form: "#{base_path}/app/packs/entrypoints/admin/offers/offer_position_form.js",
  decidim_volunteering_admin_offer_position_members: "#{base_path}/app/packs/entrypoints/admin/offers/offer_position_members.js",
  decidim_volunteering_admin_offer_tag_form: "#{base_path}/app/packs/entrypoints/admin/offers/offer_tag_form.js",
  decidim_volunteering_admin_offer_tag_members: "#{base_path}/app/packs/entrypoints/admin/offers/offer_tag_members.js",
  decidim_volunteering_admin_offer_task_team_form: "#{base_path}/app/packs/entrypoints/admin/offers/offer_task_team_form.js",
  decidim_volunteering_admin_offer_task_team_members: "#{base_path}/app/packs/entrypoints/admin/offers/offer_task_team_members.js",
  decidim_volunteering_admin_offer_message_form: "#{base_path}/app/packs/entrypoints/admin/offers/offer_message_form.js",
  decidim_volunteering_admin_offer_verifications_list: "#{base_path}/app/packs/entrypoints/admin/offers/offers_verification_list.js",
  decidim_volunteering_document_generator_form_admin: "#{base_path}/app/packs/entrypoints/document_generator_form_admin.js",
  decidim_volunteering_document_generation_form_admin: "#{base_path}/app/packs/entrypoints/document_generation_form_admin.js",
  decidim_volunteering_document_generator_document_template: "#{base_path}/app/packs/entrypoints/decidim_volunteering_document_generator_document_template.js",
  decidim_volunteering_offers: "#{base_path}/app/packs/entrypoints/decidim_volunteering_offers.js",
  decidim_volunteering_offers_work_cards: "#{base_path}/app/packs/entrypoints/decidim_volunteering_offers_work_cards.js",
  decidim_volunteering_offers_work_cards_form: "#{base_path}/app/packs/entrypoints/decidim_volunteering_offers_work_cards_form.js",
  decidim_volunteering_offers_catalogs: "#{base_path}/app/packs/entrypoints/decidim_volunteering_offers_catalogs.js",
  decidim_volunteering_offers_files: "#{base_path}/app/packs/entrypoints/decidim_volunteering_offers_files.js",
  decidim_volunteering_offer_documents: "#{base_path}/app/packs/entrypoints/decidim_volunteering_offer_documents.js",
  decidim_volunteering_event: "#{base_path}/app/packs/entrypoints/decidim_volunteering_event.js",
  decidim_volunteering_event_form: "#{base_path}/app/packs/entrypoints/decidim_volunteering_event_form.js",
  decidim_volunteering_events: "#{base_path}/app/packs/entrypoints/decidim_volunteering_events.js",
  decidim_volunteering_events_admin: "#{base_path}/app/packs/entrypoints/decidim_volunteering_events_admin.js",
  decidim_volunteering_events_admin_events: "#{base_path}/app/packs/entrypoints/decidim_volunteering_events_admin_events.js",
  decidim_volunteering_offers_admin: "#{base_path}/app/packs/entrypoints/decidim_volunteering_offers_admin.js",
  decidim_volunteering_offers_individual_applications: "#{base_path}/app/packs/entrypoints/decidim_volunteering_offers_individual_applications.js",
  decidim_volunteering_offer_accepted_volunteers: "#{base_path}/app/packs/entrypoints/decidim_volunteering_offer_accepted_volunteers.js",
  decidim_volunteering_offers_volunteer_details: "#{base_path}/app/packs/entrypoints/decidim_volunteering_offers_volunteer_details.js",
  decidim_volunteering_offers_admin_event_registrations: "#{base_path}/app/packs/entrypoints/decidim_volunteering_offers_admin_event_registrations.js",
  decidim_cms_navigation_admin: "#{base_path}/app/packs/entrypoints/decidim_cms_navigation_admin.js",
  decidim_volunteering_shared_offer_top_bar: "#{base_path}/app/packs/entrypoints/shared/offer_top_bar.js",
  decidim_volunteering_news_admin: "#{base_path}/app/packs/entrypoints/decidim_volunteering_news_admin.js",
  decidim_volunteering_news_form_admin: "#{base_path}/app/packs/entrypoints/decidim_volunteering_news_form_admin.js",
  decidim_volunteering_news_trash_admin: "#{base_path}/app/packs/entrypoints/decidim_volunteering_news_trash_admin.js",
  decidim_volunteering_knowledge_base: "#{base_path}/app/packs/entrypoints/decidim_volunteering_knowledge_base.js",
  decidim_volunteering_user_application_details: "#{base_path}/app/packs/entrypoints/decidim_volunteering_user_application_details.js",
  decidim_volunteering_institutions: "#{base_path}/app/packs/entrypoints/decidim_volunteering_institutions.js",
  decidim_volunteering_institution_edit: "#{base_path}/app/packs/entrypoints/decidim_volunteering_institution_edit.js",
  decidim_volunteering_admin_institutions: "#{base_path}/app/packs/entrypoints/decidim_volunteering_admin_institutions.js",
  content_blocks_news_latest_news: "#{base_path}/app/packs/entrypoints/content_blocks/news/latest_news.js",
  content_blocks_offers_homepage_offers: "#{base_path}/app/packs/entrypoints/content_blocks/offers/homepage_offers.js",
  decidim_volunteering_admin_volunteers_data: "#{base_path}/app/packs/entrypoints/decidim_volunteering_admin_volunteers_data.js",
  decidim_volunteering_notifications: "#{base_path}/app/packs/entrypoints/decidim_volunteering_notifications.js"
)
Decidim::Shakapacker.register_stylesheet_import("stylesheets/decidim/cms/navigations/admin/navigations")
