module Decidim::Bulletin::Admin::Campaigns
  # A command with all the business logic to save a bulletin campaign as a draft
  class SaveAsDraftCampaignCommand < BaseCampaignCommand
    # Executes the command. Broadcasts these events:
    #
    # - :ok when everything is valid and the draft is saved.
    # - :invalid if the form wasn't valid and we couldn't proceed.
    #
    # Returns nothing.
    def call
      return broadcast(:invalid) if form.invalid?

      transaction do
        save_draft
      end

      broadcast(:ok, campaign)
    end

    private

    def save_draft
      @campaign = find_or_build_campaign
      action = @campaign.persisted? ? :update : :create

      assign_campaign_attributes(
        name: form.name,
        bulletin_list_id: form.bulletin_list_id,
        subject: form.subject,
        body: form.body,
        status: "draft"
      )
      Decidim.traceability.perform_action!(action, @campaign, form.current_user) do
        save_campaign!
      end
    end
  end
end
