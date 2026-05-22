module Decidim::Bulletin::Admin
  class EmailServersController < Decidim::Bulletin::Admin::ApplicationController
    include Decidim::Paginable
    layout "decidim/admin/bulletin"
    before_action :enforce_permission_to_admin_bulletin
    before_action :set_root_breadcrumb_item

    def index
      @email_servers = Decidim::Bulletin::EmailServer.page(params[:page]).per(params[:per_page]).order(:id)
    end

    def show
    end

    def new
      add_breadcrumb_item t("add_email_serwer", scope: "decidim.admin.bulletin.email_servers.index"), decidim_admin_bulletin.new_bulletin_email_server_path
      @form = form(Decidim::Bulletin::Admin::EmailServersForm).instance
      @form.edit_mode = false
      @form.current_organization = current_organization
    end

    def edit
      email_server = find_email_server
      return unless email_server

      add_breadcrumb_item t("edit_email_serwer", scope: "decidim.admin.bulletin.email_servers.edit"), decidim_admin_bulletin.edit_bulletin_email_server_path
      @form = form(Decidim::Bulletin::Admin::EmailServersForm).from_model(email_server)
      @form.edit_mode = true
      @form.current_organization = current_organization
    end

    def create
      @form = form(Decidim::Bulletin::Admin::EmailServersForm).from_params(params)
      @form.current_organization = current_organization

      EmailServers::CreateEmailServerCommand.call(@form) do
        on(:ok) do
          flash[:notice] = t("decidim.admin.bulletin.email_servers.create.success")
          redirect_to action: :index
        end

        on(:invalid) do
          flash[:alert] = t("decidim.admin.bulletin.email_servers.create.invalid")
          render :new
        end

        on(:connection_error) do
          # Form already has error messages from the validation
          flash.now[:alert] = t("decidim.admin.bulletin.email_servers.form.errors.connection_error")
          render :new
        end
      end
    end

    def update
      email_server = find_email_server
      return unless email_server

      @form = form(Decidim::Bulletin::Admin::EmailServersForm).from_params(params)
      @form.current_organization = current_organization

      EmailServers::UpdateEmailServerCommand.call(@form, email_server) do
        on(:ok) do
          flash[:notice] = t("decidim.admin.bulletin.email_servers.edit.success")
          redirect_to action: :index
        end

        on(:invalid) do
          flash[:alert] = t("decidim.admin.bulletin.email_servers.edit.invalid")
          render :edit
        end

        on(:not_found) do
          flash[:alert] = t("decidim.admin.bulletin.email_servers.edit.not_found", id: params[:id])
          redirect_to action: :index
        end

        on(:connection_error) do
          # Form already has error messages from the validation
          flash.now[:alert] = t("decidim.admin.bulletin.email_servers.form.errors.connection_error", error: @form.errors[:base].join(", "))
          render :edit
        end
      end
    end

    def destroy
      email_server = find_email_server
      return unless email_server

      EmailServers::DeleteEmailServerCommand.call(email_server) do
        on(:ok) do
          flash[:notice] = t("decidim.admin.bulletin.email_servers.delete.success")
          redirect_to action: :index
        end

        on(:invalid) do
          flash[:alert] = t("decidim.admin.bulletin.email_servers.delete.email_server_in_use",
                            count: Decidim::Bulletin::List.where(email_server_id: email_server.id).count)
          redirect_to action: :index
        end

        on(:not_found) do
          flash[:alert] = t("decidim.admin.bulletin.email_servers.delete.error")
          redirect_to action: :index
        end
      end
    end

    private

    def find_email_server
      email_server = Decidim::Bulletin::EmailServer.find_by(id: params[:id])
      if email_server.nil?
        flash[:alert] = t("decidim.admin.bulletin.email_servers.edit.not_found", id: params[:id])
        redirect_to action: :index
        return nil
      end
      email_server
    end

    def set_root_breadcrumb_item
      add_breadcrumb_item t("email_servers", scope: "decidim.admin.bulletin.menu"), decidim_admin_bulletin.bulletin_email_servers_path
    end

    def enforce_permission_to_admin_bulletin
      enforce_permission_to :manage, :bulletin
    end
  end
end
