# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class CategoriesController < Decidim::Volunteering::Offers::Admin::ApplicationController
          include Decidim::ResourceHelper
          include Paginable

          before_action :check_manage_permissions

          def index
            @categories = paginate(categories)
          end

          def new
            redirect_to offers_path
          end

          def edit
            redirect_to offers_path
          end

          def create
            redirect_to offers_path

            @form = category_form.from_params(params)

            Decidim::Volunteering::Offers::Admin::CreateCategory.call(@form) do
              on(:ok) do
                flash[:notice] = I18n.t("save.success", scope: "volunteering_plat.notices.crud")
                redirect_to categories_path
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("form_invalid", scope: "volunteering_plat.notices.crud")
                render action: "new"
              end
            end
          end

          def update
            redirect_to offers_path

            @form = category_form.from_params(params)

            Decidim::Volunteering::Offers::Admin::UpdateCategory.call(@form, category) do
              on(:ok) do
                flash[:notice] = I18n.t("save.success", scope: "volunteering_plat.notices.crud")
                redirect_to categories_path
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("form_invalid", scope: "volunteering_plat.notices.crud")
                render action: "edit"
              end
            end
          end

          def destroy

            redirect_to offers_path

            Decidim::Volunteering::Offers::Admin::DestroyCategory.call(category, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("categories.destroy.success", scope: "decidim.volunteering.offers.admin")
                redirect_to categories_path
              end

              on(:invalid) do |reason|
                if reason == :category_in_use
                  flash[:alert] = I18n.t("categories.destroy.category_in_use", scope: "decidim.volunteering.offers.admin")
                else
                  flash[:alert] = I18n.t("categories.destroy.error", scope: "decidim.volunteering.offers.admin")
                end
                redirect_to categories_path
              end
            end
          end

          private

          def check_manage_permissions
            enforce_permission_to(:manage, :offers_categories)
          end

          def category_form
            form(Decidim::Volunteering::Offers::Admin::CategoryForm)
          end

          def categories
            @categories ||= Decidim::Volunteering::Offers::Category.where(organization: current_organization)
          end

          def category
            @category ||= categories.find(params[:id])
          end
        end
      end
    end
  end
end
