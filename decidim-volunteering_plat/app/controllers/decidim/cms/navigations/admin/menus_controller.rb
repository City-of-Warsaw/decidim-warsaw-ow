# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      module Admin
        class MenusController < ApplicationController
          include Decidim::TranslatableAttributes

          helper AdminMenuHelper

          layout "decidim/admin/menus"

          helper_method :menus, :menu, :blank_menu_item

          def index
            enforce_permission_to(:read, :menus)
          end

          def new
            enforce_permission_to(:create, :menus)
            @form = form(Decidim::Cms::Navigations::MenuForm).instance
          end

          def create
            enforce_permission_to(:create, :menus)

            @form = form(Decidim::Cms::Navigations::MenuForm).from_params(params)

            Decidim::Cms::Navigations::CreateMenu.call(@form) do
              on(:ok) do
                flash[:notice] = I18n.t("menus.create.success", scope: "decidim.cms.navigations.admin")
                redirect_to menus_path
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("menus.create.error", scope: "decidim.cms.navigations.admin")
                render :new
              end
            end
          end

          def edit
            enforce_permission_to(:manage, :menus)
            @form = form(Decidim::Cms::Navigations::MenuForm).from_model(menu)
          end

          def update
            enforce_permission_to(:manage, :menus)
            @form = form(Decidim::Cms::Navigations::MenuForm).from_params(params)

            Decidim::Cms::Navigations::UpdateMenu.call(@form, menu, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("menus.update.success", scope: "decidim.cms.navigations.admin")
                redirect_to menus_path
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("menus.update.error", scope: "decidim.cms.navigations.admin")
                render :edit
              end
            end
          end

          def destroy
            enforce_permission_to(:manage, :menus)

            Decidim::Cms::Navigations::DestroyMenu.call(menu, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("menus.destroy.success", scope: "decidim.cms.navigations.admin")
                redirect_to menus_path
              end
              on(:has_items) do
                flash[:notice] = I18n.t("menus.destroy.has_items", scope: "decidim.cms.navigations.admin")
                redirect_to menus_path
              end
            end
          end

          private

          def blank_menu_item
            @blank_menu_item ||= Decidim::Cms::Navigations::MenuItemForm.new
          end

          def menu
            @menu ||= menus.find(params[:id])
          end

          def menus
            @menus = Decidim::Cms::Navigations::Menu.where(organization: current_organization).order(id: :asc)
          end
        end
      end
    end
  end
end
