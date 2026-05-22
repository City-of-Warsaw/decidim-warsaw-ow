module Decidim::Bulletin::Admin::Campaigns
  # A command to send test emails for bulletin campaigns
  class SendTestCampaignEmailCommand < Decidim::Command
    # Public: Initializes the command.
    #
    # campaign - The campaign with the email content
    # recipient_email - The email address to send the test to (usually current user's email)
    def initialize(campaign, recipient_email)
      @campaign = campaign
      @recipient_email = recipient_email
      @logger = Rails.logger
    end

    # Executes the command. Broadcasts these events:
    #
    # - :ok when the test email was sent successfully
    # - :error if there was an error sending the email
    #
    # Returns nothing.
    def call
      send_test_email
      broadcast(:ok)
    rescue StandardError => e
      @logger.error("Failed to send test email: #{e.message}")
      broadcast(:error, e.message)
    end

    private

    attr_reader :campaign, :recipient_email

    def send_test_email
      bulletin_list = Decidim::Bulletin::List.find(campaign.bulletin_list_id)

      enricher = Decidim::Bulletin::Email::CompositeEmailEnricher.new([
                                                                        Decidim::Bulletin::Email::EmailEventsTrackingEnricher.new(campaign.id, nil),
                                                                        Decidim::Bulletin::Email::EmailUnsubscribeEnricher.new(campaign.id, "TEST_UNSUBSCRIPTION_TOKEN")
                                                                      ])
      enriched_body = enricher.enrich(campaign.body)

      Decidim::Bulletin::Admin::BulletinCampaignMailer.send_email(
        bulletin_list.email_server,
        recipient_email,
        campaign.subject,
        enriched_body,
        {} # No additional headers for test emails
      ).deliver_now
    end
  end
end
