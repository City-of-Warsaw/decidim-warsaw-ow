module Decidim
  module Bulletin
    module Admin
      class SendBulletinCampaignJob < ApplicationJob
        include Sidekiq::Status::Worker
        retry_on Exception, wait: :exponentially_longer, attempts: Float::INFINITY
        queue_as :default

        def perform(campaign_id)
          Rails.logger.info("Starting campaign with ID #{campaign_id}")
          campaign = Decidim::Bulletin::Campaign.find(campaign_id)
          if campaign
            campaign.status = "pending"
            campaign.save!
            subject = campaign.subject
            body = campaign.body
            list = Decidim::Bulletin::List.find(campaign.bulletin_list_id)
            email_server = Decidim::Bulletin::EmailServer.find(list.email_server_id)
            Decidim::Bulletin::ListSubscription.where(bulletin_list_id: list.id, unsubscribed_at: nil).find_each(batch_size: 50) do |subscription|
              unless subscription.display_gdpr_accepted
                Rails.logger.info("Skipping subscription with ID #{subscription.id} due to GDPR acceptance.")
                next
              end

              # Skip if the subscription is already unsubscribed
              if subscription.unsubscribed?
                Rails.logger.info("Skipping unsubscribed subscription with ID #{subscription.id}.")
                next
              end

              # Skip if subscription is not confirmed
              if subscription.confirmed_at == nil
                Rails.logger.info("Skipping unconfirmed subscription with ID #{subscription.id}.")
                next
              end

              begin
                # Get the organization from the list
                organization = list.organization

                enricher = Decidim::Bulletin::Email::CompositeEmailEnricher.new([
                                                                                  Decidim::Bulletin::Email::EmailEventsTrackingEnricher.new(campaign.id, subscription.id),
                                                                                  Decidim::Bulletin::Email::EmailUnsubscribeEnricher.new(campaign.id, subscription.unsubscribe_token)
                                                                                ])

                enhanced_body = enricher.enrich(body)
                unsubscribe_url = Decidim::Bulletin::EmailUrlHelper.bulletin_unsubscribe_url(campaign_id, subscription.unsubscribe_token)
                campaign_tag = campaign.name.downcase.gsub(/[^a-z0-9]+/, "-")
                headers = {
                  "List-Unsubscribe" => "<#{unsubscribe_url}>",
                  "List-Unsubscribe-Post" => "List-Unsubscribe=One-Click",
                  "X-Campaign-ID" => campaign.id.to_s,
                  "X-Campaign-Name" => campaign.name,
                  "X-Campaign-Tag" => campaign_tag
                }

                Rails.logger.info("Send campaign email to subscriber: #{subscription.id}")
                # Try to send the email
                Decidim::Bulletin::Admin::BulletinCampaignMailer.send_email(
                  email_server,
                  subscription.email,
                  subject,
                  enhanced_body,
                  headers
                ).deliver_now

                # Track the sent email only after successful delivery
                Decidim::Bulletin::CampaignEmailEvent.create!(
                  campaign:,
                  subscription:,
                  event_type: "sent"
                )

                Rails.logger.info("Email successfully sent to #{subscription.email}")
              rescue StandardError => e
                Rails.logger.error do
                  "Failed to send email to #{subscription.email}: #{e.message}\n" \
                    "Backtrace:\n#{e.backtrace.join("\n")}"
                end
                # Don't track failed sends, but continue with next subscription
              end
            end
            campaign.status = "delivered"
            campaign.save!
            Rails.logger.info("Campaign with ID #{campaign_id} sent successfully.")
          else
            Rails.logger.error("Campaign with ID #{campaign_id} not found.")
          end
        end
      end
    end
  end
end
