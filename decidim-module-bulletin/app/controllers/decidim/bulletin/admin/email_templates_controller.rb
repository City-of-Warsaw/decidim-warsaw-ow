module Decidim::Bulletin::Admin
  class EmailTemplatesController < Decidim::Bulletin::Admin::ApplicationController
    include Decidim::Paginable
    layout "decidim/admin/bulletin"
    before_action :enforce_permission_to_admin_bulletin
    before_action :set_root_breadcrumb_item

    def index
      @items = Decidim::Bulletin::EmailTemplate.page(params[:page]).per(params[:per_page]).order(:id)
    end

    def new
      add_breadcrumb_item t("add_template", scope: "decidim.admin.bulletin.templates.index"), decidim_admin_bulletin.new_email_template_path
      @form = form(Decidim::Bulletin::Admin::EmailTemplateForm).instance
      @form.current_organization = current_organization
    end

    def edit
      @model = find_template
      return unless @model

      add_breadcrumb_item t("edit_template", scope: "decidim.admin.bulletin.templates.edit"), decidim_admin_bulletin.edit_email_template_path
      @form = form(Decidim::Bulletin::Admin::EmailTemplateForm).from_model(@model)
      @form.current_organization = current_organization
    end

    def create
      @form = form(Decidim::Bulletin::Admin::EmailTemplateForm).from_params(params)
      @form.current_organization = current_organization

      Decidim::Bulletin::Admin::EmailTemplates::CreateEmailTemplateCommand.call(@form) do
        on(:ok) do
          flash[:notice] = t("decidim.admin.bulletin.templates.create.success")
          redirect_to email_templates_path
        end

        on(:invalid) do
          flash.now[:alert] = t("decidim.admin.bulletin.templates.create.invalid")
          render :new
        end
      end
    end

    def update
      @model = find_template
      return unless @model

      @form = form(Decidim::Bulletin::Admin::EmailTemplateForm).from_params(params)
      @form.current_organization = current_organization

      Decidim::Bulletin::Admin::EmailTemplates::UpdateEmailTemplateCommand.call(@form, @model) do
        on(:ok) do
          flash[:notice] = t("decidim.admin.bulletin.templates.edit.success")
          redirect_to action: :index
        end

        on(:invalid) do
          flash[:alert] = t("decidim.admin.bulletin.templates.edit.invalid")
          render :edit
        end

        on(:not_found) do
          flash[:alert] = t("decidim.admin.bulletin.templates.edit.not_found", id: params[:id])
          redirect_to action: :index
        end
      end
    end

    def destroy
      @model = find_template
      return unless @model

      Decidim::Bulletin::Admin::EmailTemplates::DeleteEmailTemplateCommand.call(@model) do
        on(:ok) do
          flash[:notice] = t("decidim.admin.bulletin.templates.delete.success")
          redirect_to action: :index
        end

        on(:invalid) do |message|
          flash[:alert] = message || t("decidim.admin.bulletin.templates.delete.error", id: params[:id])
          redirect_to action: :index
        end
      end
    end

    private

    def find_template
      template = Decidim::Bulletin::EmailTemplate.find_by(id: params[:id])
      if template.nil?
        flash[:alert] = t("decidim.admin.bulletin.templates.edit.not_found", id: params[:id])
        redirect_to action: :index
        return nil
      end
      template
    end

    def set_root_breadcrumb_item
      add_breadcrumb_item t("email_templates", scope: "decidim.admin.bulletin.menu"), decidim_admin_bulletin.email_templates_path
    end

    def enforce_permission_to_admin_bulletin
      enforce_permission_to :manage, :bulletin
    end
  end
end
