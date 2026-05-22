# frozen_string_literal: true

module Decidim
  module Admin
    module Organization
      class PartnersController < ApplicationController

        before_action :check_permissions

        helper_method :partner_organizations

        layout "decidim/admin/settings"

        def new
          @form = form(Decidim::Admin::Organization::PartnerOrganizationForm).instance
        end

        def create
          @form = form(Decidim::Admin::Organization::PartnerOrganizationForm).from_params(params)

          Decidim::Admin::Organization::PartnerOrganizations::CreatePartnerOrganization.call(@form) do
            on(:ok) do
              flash[:notice] = t("decidim.admin.organization.partner_organizations.create.success")
              redirect_to decidim_admin_organization.partners_path
            end

            on(:invalid) do
              flash[:alert] = t("decidim.admin.organization.partner_organizations.create.error")
              render :new
            end
          end
        end

        def edit
          @form = form(Decidim::Admin::Organization::PartnerOrganizationForm).from_model(partner_organization)
        end

        def update
          @form = form(Decidim::Admin::Organization::PartnerOrganizationForm).from_params(params)

          Decidim::Admin::Organization::PartnerOrganizations::UpdatePartnerOrganization.call(@form, partner_organization) do
            on(:ok) do
              flash[:notice] = t("decidim.admin.organization.partner_organizations.update.success")
              redirect_to decidim_admin_organization.partners_path
            end

            on(:invalid) do
              flash[:alert] = t("decidim.admin.organization.partner_organizations.update.error")
              render :edit
            end
          end
        end

        def destroy
          Decidim::Admin::Organization::PartnerOrganizations::DestroyPartnerOrganization.call(partner_organization) do
            on(:ok) do
              flash[:notice] = t("decidim.admin.organization.partner_organizations.destroy.success")
            end

            on(:invalid) do
              flash[:alert] = t("decidim.admin.organization.partner_organizations.destroy.error")
            end
          end

          redirect_to decidim_admin_organization.partners_path
        end

        private

        def check_permissions
          enforce_permission_to(:manage, :partner_organizations)
        end

        def partner_organization
          @partner_organization ||= Decidim::Volunteering::PartnerOrganization.find(params[:id])
        end

        def partner_organizations
          @partner_organizations ||= Decidim::Volunteering::ActivePartnerOrganizations.new(current_organization).query
        end
      end
    end
  end
end
