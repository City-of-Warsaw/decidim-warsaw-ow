module Decidim::Bulletin::Admin::Campaigns
  # A command with all the business logic to delete a bulletin campaign
  class DeleteCampaignCommand < Decidim::Command
    # Public: Initializes the command.
    #
    # campaign - The campaign to delete
    def initialize(campaign)
      @campaign = campaign
    end

    # Executes the command. Broadcasts these events:
    #
    # - :ok when everything is valid and the campaign is deleted.
    # - :invalid if the campaign is in pending status and can't be deleted.
    #
    # Returns nothing.
    def call
      return broadcast(:invalid) if campaign.status == Decidim::Bulletin::Campaign.statuses[:pending]

      Decidim.traceability.perform_action!(:delete, campaign, current_user) do
        transaction do
          delete_campaign
        end
      end

      broadcast(:ok)
    end

    private

    attr_reader :campaign

    def delete_campaign
      campaign.destroy!
    end
  end
end
