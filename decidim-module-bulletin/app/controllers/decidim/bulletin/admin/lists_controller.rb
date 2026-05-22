module Decidim::Bulletin::Admin
  class ListsController < Decidim::Bulletin::Admin::ApplicationController
    include Decidim::Paginable
    layout "decidim/admin/bulletin"
    before_action :enforce_permission_to_admin_bulletin
    before_action :set_root_breadcrumb_item

    def index
      @items = Decidim::Bulletin::List
               .page(params[:page])
               .per(params[:per_page])
               .order(:id)
               .with_active_subscription_counts
    end

    def new
      @form = form(Decidim::Bulletin::Admin::ListForm).instance
      @form.current_organization = current_organization
      add_breadcrumb_item t("add_list", scope: "decidim.admin.bulletin.lists.index"), decidim_admin_bulletin.new_bulletin_list_path
    end

    def edit
      @model = find_list
      return unless @model

      @form = form(Decidim::Bulletin::Admin::ListForm).from_model(@model)
      @form.current_organization = current_organization
      add_breadcrumb_item t("title", scope: "decidim.admin.bulletin.lists.edit", name: @model.name), decidim_admin_bulletin.edit_bulletin_list_path
    end

    def create
      @form = form(Decidim::Bulletin::Admin::ListForm).from_params(params)
      @form.current_organization = current_organization

      Decidim::Bulletin::Admin::Lists::CreateListCommand.call(@form) do
        on(:ok) do
          flash[:notice] = t("decidim.admin.bulletin.lists.create.success")
          redirect_to bulletin_lists_path
        end

        on(:invalid) do
          flash.now[:alert] = t("decidim.admin.bulletin.lists.create.invalid")
          render :new
        end
      end
    end

    def update
      @model = find_list
      return unless @model

      @form = form(Decidim::Bulletin::Admin::ListForm).from_params(params)
      @form.current_organization = current_organization

      Decidim::Bulletin::Admin::Lists::UpdateListCommand.call(@form, @model) do
        on(:ok) do
          flash[:notice] = t("decidim.admin.bulletin.lists.edit.success")
          redirect_to action: :index
        end

        on(:invalid) do
          flash.now[:alert] = t("decidim.admin.bulletin.lists.edit.invalid")
          render :edit
        end

        on(:not_found) do
          flash[:alert] = t("decidim.admin.bulletin.lists.edit.not_found", id: params[:id])
          redirect_to action: :index
        end
      end
    end

    def destroy
      @model = find_list
      return unless @model

      Decidim::Bulletin::Admin::Lists::DeleteListCommand.call(@model) do
        on(:ok) do
          flash[:notice] = t("decidim.admin.bulletin.lists.delete.success")
          redirect_to action: :index
        end

        on(:invalid) do |message|
          flash[:alert] = message || t("decidim.admin.bulletin.lists.delete.error")
          redirect_to action: :index
        end

        on(:cannot_delete_system_list) do
          flash[:alert] = t("decidim.admin.bulletin.lists.delete.cannot_remove_default_list", id: params[:id])
          redirect_to action: :index
        end

        on(:cannot_delete_with_references) do |count|
          flash[:alert] = t("decidim.admin.bulletin.lists.delete.cannot_remove_list_with_references", count:)
          redirect_to action: :index
        end
      end
    end

    private

    def find_list
      list = Decidim::Bulletin::List.find_by(id: params[:id])
      if list.nil?
        flash[:alert] = t("decidim.admin.bulletin.lists.edit.not_found", id: params[:id])
        redirect_to action: :index
        return nil
      end
      list
    end

    def set_root_breadcrumb_item
      add_breadcrumb_item t("lists", scope: "decidim.admin.bulletin.menu"), decidim_admin_bulletin.bulletin_lists_path
    end

    def enforce_permission_to_admin_bulletin
      enforce_permission_to :manage, :bulletin
    end
  end
end
