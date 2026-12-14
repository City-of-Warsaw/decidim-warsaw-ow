# frozen_string_literal: true

require "rails"
require "decidim/core"
require "wicked_pdf"
require "decidim/volunteering_plat/overrides/gus_bir1"
require "decidim/volunteering_plat/overrides/graphql_api"
require "decidim/volunteering_plat/overrides/cells_paginate"
require "decidim/volunteering_plat/menu_item"
require "decidim/volunteering_plat/content_blocks/registry_manager"
require "decidim/volunteering/migration/engine"

module Decidim
  module VolunteeringPlat
    # This is the engine that runs on the public interface of VolunteeringPlat.
    class Engine < ::Rails::Engine
      isolate_namespace Decidim::VolunteeringPlat

      initializer "decidim_volunteering_plat.ignore_overrides" do
        Rails.autoloaders.main.ignore(root.join("app/overrides"))
      end

      initializer "decidim_volunteering_plat.webpacker.assets_path" do
        Decidim.register_assets_path File.expand_path("app/packs", root)
      end

      initializer "decidim_volunteering_plat.add_extra_filter_params" do
        Rails.application.config.filter_parameters += [
          :pesel, :phone_number, :passport_number, :residence_card_number,
          :street_name, :building_no, :apartment_no, :postal_code, :city,
          :telephone_number, :amenities, :guardian_consent_email
        ]
      end

      initializer "decidim_volunteering_plat.add_content_blocks_to_pages" do
        config.to_prepare do
          Decidim.config.page_blocks += %w(dostepnosc)
        end
      end

      initializer "decidim_volunteering_plat.roles" do
        Decidim.config.user_roles.concat(Decidim::VolunteeringPlat::ROLES)
      end

      initializer "decidim_volunteering_plat.overrides" do
        config.to_prepare do
          Decidim::LayoutHelper.include(Decidim::Volunteering::IconHelper)
          Decidim::FormBuilder.include(Decidim::FormBuilderExtended)
          Decidim::ActionLog.include(Decidim::Volunteering::ActionLogExtended)
          Decidim::TooltipHelper.include(Decidim::VolunteeringPlat::TooltipHelper)
          Decidim::MenuItem.include(Decidim::VolunteeringPlat::MenuItem)
          Decidim::MenuItemPresenter.include(Decidim::Volunteering::MenuItemPresenter)
          Decidim::MetaTagsHelper.include(MetaTagsHelper)
          AdminInputScrubber.include(Decidim::Volunteering::AdminInputScrubber)
        end
      end

      initializer "decidim_volunteering_plat.overrides", after: "decidim.action_controller" do
        config.to_prepare do
          Decidim::User.include(Decidim::Volunteering::Accounts::UserExtended)
          Decidim::User.include(Decidim::Volunteering::Messaging::UserExtended)
          Decidim::Devise::ConfirmationsController.include(Headers::ContentSecurityPolicy)
          Decidim::Devise::InvitationsController.include(Headers::ContentSecurityPolicy)
          Decidim::Devise::OmniauthRegistrationsController.include(Headers::ContentSecurityPolicy)
          Decidim::Devise::PasswordsController.include(Headers::ContentSecurityPolicy)
          Decidim::Devise::RegistrationsController.include(Headers::ContentSecurityPolicy)
          Decidim::Devise::SessionsController.include(Headers::ContentSecurityPolicy)
          Decidim::Devise::UnlocksController.include(Headers::ContentSecurityPolicy)
          Decidim::ApplicationMailer.include(Decidim::Volunteering::ExtendedApplicationMailer)
        end
      end

      initializer "decidim_volunteering_plat.patch_gus_bir1" do
        config.to_prepare do
          ::GusBir1::Client.include(Decidim::VolunteeringPlat::Overrides::GusBir1)
        end
      end

      initializer "decidim_volunteering_plat.restrict_graphql_api" do
        config.to_prepare do
          Decidim::Api::ApplicationController.include(Decidim::VolunteeringPlat::Overrides::GraphqlApiAccess)
          Decidim::Core::UserEntityList.prepend(Decidim::VolunteeringPlat::Overrides::GraphqlUserList)
          Decidim::Core::UserEntityFinder.prepend(Decidim::VolunteeringPlat::Overrides::GraphqlUserFinder)
        end
      end

      initializer "decidim_volunteering_plat.cells_paginate" do
        config.to_prepare do
          ::Kaminari::Helpers::Tag.prepend(Decidim::VolunteeringPlat::Overrides::KaminariCellPartials)
        end
      end

      initializer "decidim_volunteering_plat.content_blocks" do
        Decidim::VolunteeringPlat::ContentBlocks::RegistryManager.register!
      end

      initializer "decidim_volunteering_plat.register_custom_user_menu" do
        Decidim.menu :custom_user_menu do |menu|
          menu.add_item :account,
                        I18n.t("account", scope: "layouts.decidim.user_profile"),
                        decidim.account_path,
                        position: 1.0,
                        active: :exact

          menu.add_item :notifications_settings,
                        I18n.t("notifications_settings", scope: "layouts.decidim.user_profile"),
                        decidim.notifications_settings_path,
                        position: 1.1

          menu.add_item :multi_factor_auth,
                        I18n.t("multi_factor_auth", scope: "layouts.decidim.user_profile"),
                        decidim_volunteering_multi_factor_auth.multi_factor_auth_path,
                        position: 1.15,
                        if: current_user&.eligible_for_multi_factor_auth?

          if available_verification_workflows.any?
            menu.add_item :authorizations,
                          I18n.t("authorizations", scope: "layouts.decidim.user_profile"),
                          decidim_verifications.authorizations_path,
                          position: 1.2
          end

          menu.add_item :my_subscriptions,
                        I18n.t("my_subscriptions", scope: "decidim.account.menu"),
                        decidim_bulletin.my_subscriptions_path,
                        position: 1.6,
                        if: current_user&.organizer? || current_user&.volunteer?

          menu.add_item :delete_account,
                        t("delete_my_account", scope: "layouts.decidim.user_profile"),
                        decidim.delete_account_path,
                        position: 999,
                        active: :exact
        end
      end
    end
  end
end
