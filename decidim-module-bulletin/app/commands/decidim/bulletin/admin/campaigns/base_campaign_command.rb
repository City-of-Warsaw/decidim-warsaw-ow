module Decidim::Bulletin::Admin::Campaigns
  # Base command with common functionality for bulletin campaign operations
  class BaseCampaignCommand < Decidim::Command
    # Public: Initializes the command.
    #
    # form     - A form object with the params.
    # campaign - The campaign to update (optional)
    def initialize(form, campaign = nil)
      @form = form
      @campaign = campaign
    end

    protected

    attr_reader :form, :campaign

    def find_or_build_campaign
      if form.id.present?
        Decidim::Bulletin::Campaign.find_by(id: form.id) || Decidim::Bulletin::Campaign.new
      else
        Decidim::Bulletin::Campaign.new
      end
    end

    def assign_campaign_attributes(attributes)
      attributes[:organization] = current_organization if current_organization
      campaign.assign_attributes(attributes)
    end

    def current_organization
      form.current_organization if form.respond_to?(:current_organization)
    end

    def save_campaign!
      campaign.save!
    end
  end
end
