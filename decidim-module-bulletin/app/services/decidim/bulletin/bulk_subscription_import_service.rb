# frozen_string_literal: true

module Decidim
  module Bulletin
    # Optimized service for bulk importing subscribers with batch operations
    class BulkSubscriptionImportService
      attr_reader :list, :batch_size
      
      def initialize(list, batch_size: 1000)
        @list = list
        @batch_size = batch_size
      end

      # Main method to process bulk email import with batching
      # Returns hash with statistics about the import
      def import_emails(emails, gdpr_accepted)
        return { total_processed: 0, successful: 0, duplicates: 0, errors: 0, error_details: [] } if emails.empty?

        result = {
          total_processed: emails.size,
          successful: 0,
          duplicates: 0,
          errors: 0,
          error_details: []
        }

        ActiveRecord::Base.transaction do
          # Step 1: Find existing subscriptions in batches to avoid loading all at once
          existing_emails = find_existing_emails_in_batches(emails)
          
          # Step 2: Separate new emails from existing ones
          new_emails = emails.map(&:downcase) - existing_emails
          duplicate_emails = emails.map(&:downcase) & existing_emails
          
          result[:duplicates] = duplicate_emails.size
          
          # Step 3: Reactivate any unsubscribed existing subscriptions
          reactivated_count = reactivate_unsubscribed_subscriptions(duplicate_emails, gdpr_accepted)
          result[:successful] += reactivated_count
          
          # Step 4: Create new subscriptions in batches
          new_count = create_new_subscriptions_in_batches(new_emails, gdpr_accepted)
          result[:successful] += new_count
        end

        result
      rescue StandardError => e
        Rails.logger.error "Error in bulk subscription import: #{e.message}"
        result[:errors] = result[:total_processed] - result[:successful] - result[:duplicates]
        result[:error_details] << { error: e.message }
        result
      end

      private

      # Find existing emails in batches to avoid memory issues with large datasets
      def find_existing_emails_in_batches(emails)
        existing_emails = []
        emails.each_slice(batch_size) do |email_batch|
          batch_existing = Decidim::Bulletin::ListSubscription
            .where(bulletin_list_id: list.id)
            .where(email: email_batch.map(&:downcase))
            .where(confirmed_at: nil..Time.current) # Only confirmed subscriptions
            .where(unsubscribed_at: nil) # Only active subscriptions
            .pluck(:email)
          
          existing_emails.concat(batch_existing)
        end
        existing_emails
      end

      # Reactivate unsubscribed subscriptions that exist in the import
      def reactivate_unsubscribed_subscriptions(emails, gdpr_accepted)
        return 0 if emails.empty?

        reactivated_count = 0
        emails.each_slice(batch_size) do |email_batch|
          # Find unsubscribed subscriptions for this batch
          unsubscribed_subscriptions = Decidim::Bulletin::ListSubscription
            .where(bulletin_list_id: list.id)
            .where(email: email_batch)
            .where.not(unsubscribed_at: nil)

          # Update each subscription individually to get proper GDPR consent
          unsubscribed_subscriptions.find_each do |subscription|
            # If subscription has a user, get their GDPR consent from given_consents JSON
            user_gdpr_consent = if subscription.user&.additional_data
              key = newsletter_consent_key(subscription.user.additional_data)
              subscription.user.additional_data.given_consents&.[](key).present?
            else
              gdpr_accepted # Use default for external users
            end
            
            subscription.update(
              unsubscribed_at: nil,
              gdpr_accepted: user_gdpr_consent
            )
            
            reactivated_count += 1
          end
        end
        
        reactivated_count
      end

      # Create new subscriptions using batch insert for better performance
      def create_new_subscriptions_in_batches(emails, gdpr_accepted)
        return 0 if emails.empty?

        total_created = 0
        current_time = Time.current

        emails.each_slice(batch_size) do |email_batch|
          # Check for existing users with these emails
          existing_users = Decidim::User
            .where(email: email_batch.map(&:downcase))
            .where(decidim_organization_id: list.decidim_organization_id)
            .index_by { |u| u.email.downcase }
          
          # Prepare batch data for insert
          subscription_data = email_batch.map do |email|
            email_normalized = email.downcase
            user = existing_users[email_normalized]
            
            # If user exists, get their GDPR consent from given_consents JSON
            user_gdpr_consent = if user&.additional_data
              key = newsletter_consent_key(user.additional_data)
              user.additional_data.given_consents&.[](key).present?
            else
              gdpr_accepted # Use default for external users
            end
            
            {
              bulletin_list_id: list.id,
              user_id: user&.id,
              email: email_normalized,
              gdpr_accepted: user_gdpr_consent,
              first_name: user&.additional_data&.first_name || "",
              last_name: user&.additional_data&.last_name || "",
              confirmed_at: current_time,
              unsubscribe_token: SecureRandom.hex(32),
              subscribe_token: SecureRandom.hex(32),
              created_at: current_time,
              updated_at: current_time
            }
          end

          # Use bulk insert for better performance
          # This is much faster than individual ActiveRecord creates
          inserted_count = Decidim::Bulletin::ListSubscription.insert_all(
            subscription_data,
            unique_by: [:bulletin_list_id, :email], # Handle any race conditions
            returning: false # Don't return created records to save memory
          ).length

          total_created += inserted_count
        end

        total_created
      end

      # Returns the given_consents key that drives newsletter subscription.
      # Adults use "rodo"; minors have a separate guardian-granted newsletter
      # consent stored under "rodo_2_non_adult".
      def newsletter_consent_key(additional_data)
        return "rodo" if additional_data.nil? || additional_data.is_adult

        "rodo_2_non_adult"
      end
    end
  end
end