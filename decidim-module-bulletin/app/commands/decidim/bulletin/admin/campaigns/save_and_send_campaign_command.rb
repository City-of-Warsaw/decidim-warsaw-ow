module Decidim::Bulletin::Admin::Campaigns
  # A command with all business logic to create or update a campaign
  # and send it to a list
  class SaveAndSendCampaignCommand < BaseCampaignCommand
    # Executes the command. Broadcasts these events:
    #
    # - :ok when everything is valid and the campaign was saved and sent.
    # - :invalid if the form wasn't valid and we couldn't proceed.
    #
    # Returns nothing.
    def call
      return broadcast(:invalid) if form.invalid?

      transaction do
        @campaign = campaign_provided? ? campaign : find_or_build_campaign
        save_campaign
        send_campaign
      end

      broadcast(:ok)
    end

    private

    def campaign_provided?
      !@campaign.nil?
    end

    def save_campaign
      if campaign_provided?
        Decidim.traceability.perform_action!(:update, @campaign, form.current_user) do
          update_existing_campaign
        end
      else
        Decidim.traceability.perform_action!(:create, Decidim::Bulletin::Campaign, form.current_user) do
          create_new_campaign
        end
      end
    end

    def create_new_campaign
      @campaign = find_or_build_campaign
      save_with_queued_status
    end

    def update_existing_campaign
      save_with_queued_status
    end

    def save_with_queued_status
      assign_campaign_attributes(
        name: form.name,
        bulletin_list_id: form.bulletin_list_id,
        subject: form.subject,
        body: form.body,
        status: "queued"
      )
      save_campaign!
    end

    def send_campaign
      schedule_campaign
    end

    def schedule_campaign
      Decidim::Bulletin::Admin::SendBulletinCampaignJob.perform_later(campaign.id)
    end
  end
end
