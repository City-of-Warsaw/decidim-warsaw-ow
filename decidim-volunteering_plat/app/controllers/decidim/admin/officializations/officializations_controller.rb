# frozen_string_literal: true

module Decidim
  module Admin
    module Officializations
      class OfficializationsController < Decidim::Admin::ApplicationController

        include Decidim::Volunteering::Accounts::DestroyAccountByAdmin
        include Decidim::Admin::Officializations::OfficializationsControllerExtended

        helper Decidim::Admin::Officializations::UpdateAccountFormHelper

        helper_method :user

        layout "decidim/admin/users"

        def edit_account
          @form = form(Decidim::Admin::Officializations::AccountForm).from_model(user, user:)
        end

        def update_account
          @form = form(Decidim::Admin::Officializations::AccountForm).from_params(params, user:)
          Decidim::Admin::Officializations::UpdateAccount.call(@form, user, current_user) do
            on(:ok) do
              flash[:notice] = t("decidim.admin.officializations.account_update.success")
              redirect_to decidim_admin.officializations_path
            end
            on(:invalid) do
              flash.now[:alert] = t("decidim.admin.officializations.account_update.error")
              render :edit_account
            end
          end
        end

        def remove_account
          @user = Decidim::User.find(params[:id])
          destroy_user_account_by_admin!(@user, current_user)
          redirect_to Decidim::Admin::Engine.routes.url_helpers.officializations_path, notice: t("decidim.admin.officializations.account_deleted")
        end

        def unlock_account
          @user = Decidim::User.find(params[:id])
          Decidim::Admin::Officializations::UnlockAccount.call(@user, current_user) do
            on(:ok) do
              flash[:notice] = t("decidim.admin.officializations.account_unlocked.success")
            end
            on(:invalid) do
              flash[:alert] = t("decidim.admin.officializations.account_unlocked.error")
            end
          end
          redirect_to decidim_admin.officializations_path
        end

        private

        def collection
          @collection ||= current_organization.users.not_deleted.left_outer_joins(:user_moderation)
                                              .where.not(roles: ["vplat_volunteer"])
        end

        def user
          @user ||= Decidim::User.find(params[:id])
        end
      end
    end
  end
end
