module Decidim::Bulletin::Admin
  class CampaignsController < ApplicationController
    include Decidim::Paginable
    layout "decidim/admin/bulletin"
    before_action :enforce_permission_to_admin_bulletin
    before_action :set_root_breadcrumb_item

    def index
      @items = Decidim::Bulletin::Campaign
               .where(organization: current_organization)
               .page(params[:page])
               .per(params[:per_page])
               .order(:id)
      @email_templates = Decidim::Bulletin::EmailTemplate.where(organization: current_organization).order(:name)
    end

    def show
      @campaign = find_campaign
      return unless @campaign

      add_breadcrumb_item t("campaign_statistics", scope: "decidim.admin.bulletin.campaigns.show",
                                                   campaign_name: @campaign.name),
                          decidim_admin_bulletin.campaign_path(@campaign)
    end

    def new
      @form = Decidim::Bulletin::Admin::CampaignForm.new
      @form.current_organization = current_organization
      load_bulletin_lists
      add_breadcrumb_item t("add_new_campaign", scope: "decidim.admin.bulletin.campaigns.index"), decidim_admin_bulletin.new_campaign_path
    end

    def new_from_template
      @form = Decidim::Bulletin::Admin::CampaignForm.new
      @form.current_organization = current_organization
      load_bulletin_lists

      begin
        template = Decidim::Bulletin::EmailTemplate.find(params[:id])
        @form.body = template.html_content
        add_breadcrumb_item t("add_new_campaign_with_template", scope: "decidim.admin.bulletin.campaigns.index",
                                                                template_name: template.name), decidim_admin_bulletin.new_campaign_path
      rescue ActiveRecord::RecordNotFound
        flash[:alert] = t("template_not_found", scope: "decidim.admin.bulletin.campaigns.common")
        redirect_to action: :new
        return
      end

      render :new
    end

    def edit
      campaign = find_campaign
      return unless campaign

      @form = form(Decidim::Bulletin::Admin::CampaignForm).from_model(campaign)
      @form.current_organization = current_organization
      load_bulletin_lists
      add_breadcrumb_item t("edit_campaign", scope: "decidim.admin.bulletin.campaigns.edit"), decidim_admin_bulletin.edit_campaign_path(campaign)
      render :edit
    end

    # Save and send a bulletin campaign
    def create
      @form = form(Decidim::Bulletin::Admin::CampaignForm).from_params(params)
      @form.current_organization = current_organization

      Campaigns::SaveAndSendCampaignCommand.call(@form) do
        on(:ok) do |campaign|
          flash[:notice] = t("success", scope: "decidim.admin.bulletin.campaigns.create")
          redirect_to campaigns_path
        end

        on(:invalid) do
          flash.now[:alert] = t("invalid", scope: "decidim.admin.bulletin.campaigns.create")
          load_bulletin_lists
          render :new
        end
      end
    end

    def create_draft
      @form = form(Decidim::Bulletin::Admin::CampaignForm).from_params(params)
      @form.current_organization = current_organization

      Campaigns::SaveAsDraftCampaignCommand.call(@form) do
        on(:ok) do |campaign|
          flash[:notice] = t("draft_saved", scope: "decidim.admin.bulletin.campaigns.create")
          redirect_to edit_campaign_path(id: campaign.id)
        end

        on(:invalid) do
          flash.now[:alert] = t("invalid", scope: "decidim.admin.bulletin.campaigns.create")
          load_bulletin_lists
          render :new
        end
      end
    end

    def send_test_email
      @form = form(Decidim::Bulletin::Admin::CampaignForm).from_params(params)
      @form.current_organization = current_organization
      
      # Determine email address for test sending
      test_email_address = @form.test_email.presence || current_user.email
      
      # First, save the campaign as a draft
      campaign = nil
      Campaigns::SaveAsDraftCampaignCommand.call(@form) do
        on(:ok) do |saved_campaign|
          campaign = saved_campaign
        end

        on(:invalid) do
          flash.now[:alert] = t("invalid", scope: "decidim.admin.bulletin.campaigns.send_test_email")
          load_bulletin_lists
          render :new
          return
        end
      end

      # Then, send the test email
      Campaigns::SendTestCampaignEmailCommand.call(campaign, test_email_address) do
        on(:ok) do
          flash[:notice] = t("success", scope: "decidim.admin.bulletin.campaigns.send_test_email", email: test_email_address)
          redirect_to edit_campaign_path(id: campaign.id)
        end

        on(:error) do |error_message|
          flash[:alert] = t("error", scope: "decidim.admin.bulletin.campaigns.send_test_email", error: error_message)
          redirect_to edit_campaign_path(id: campaign.id)
        end
      end
    end

    def update_draft
      @form = form(Decidim::Bulletin::Admin::CampaignForm).from_params(params)
      @form.current_organization = current_organization
      Campaigns::SaveAsDraftCampaignCommand.call(@form) do
        on(:ok) do |campaign|
          flash[:notice] = t("draft_saved", scope: "decidim.admin.bulletin.campaigns.create")
          redirect_to edit_campaign_path(id: campaign.id)
        end

        on(:invalid) do
          flash.now[:alert] = t("invalid", scope: "decidim.admin.bulletin.campaigns.edit")
          load_bulletin_lists
          render :edit
        end
      end
    end

    def update
      @form = form(Decidim::Bulletin::Admin::CampaignForm).from_params(params)
      campaign = find_campaign
      return unless campaign

      Campaigns::SaveAndSendCampaignCommand.call(@form, campaign) do
        on(:ok) do
          flash[:notice] = t("success", scope: "decidim.admin.bulletin.campaigns.edit")
          redirect_to campaigns_path
        end

        on(:invalid) do
          flash.now[:alert] = t("invalid", scope: "decidim.admin.bulletin.campaigns.edit")
          load_bulletin_lists
          render :edit
        end

        on(:not_found) do
          flash[:alert] = t("not_found", scope: "decidim.admin.bulletin.campaigns.edit", id: params[:id])
          redirect_to campaigns_path
        end
      end
    end

    def destroy
      campaign = find_campaign
      return unless campaign

      Campaigns::DeleteCampaignCommand.call(campaign) do
        on(:ok) do
          flash[:notice] = t("success", scope: "decidim.admin.bulletin.campaigns.delete")
          redirect_to action: :index
        end

        on(:invalid) do
          flash[:alert] = t("cannot_remove_campaign_in_pending_status", scope: "decidim.admin.bulletin.campaigns.delete", id: params[:id])
          redirect_to action: :index
        end
      end
    end

    private

    def set_root_breadcrumb_item
      add_breadcrumb_item t("campaigns", scope: "decidim.admin.bulletin.menu"), decidim_admin_bulletin.campaigns_path
    end

    def find_campaign(id = params[:id])
      campaign = Decidim::Bulletin::Campaign.find_by(id:)
      if campaign.nil?
        flash[:alert] = t("not_found", scope: "decidim.admin.bulletin.campaigns.common", id:)
        redirect_to action: :index
        return nil
      end
      campaign
    end

    def load_bulletin_lists
      @bulletin_lists = Decidim::Bulletin::List.where(organization: current_organization).order(:name)
    end

    def enforce_permission_to_admin_bulletin
      enforce_permission_to :manage, :bulletin
    end
  end
end
