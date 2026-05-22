# frozen_string_literal: true

module Decidim
  module Bulletin
    module Admin
      module ListSubscriptions
        # A command with all the business logic to bulk create subscriptions to a bulletin list
        class BulkCreateListSubscriptionCommand < BaseListSubscriptionCommand
          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid and subscriptions were processed.
          # - :invalid if the form wasn't valid and we couldn't proceed.
          #
          # Returns nothing.
          def call
            return broadcast(:invalid) if form.invalid?

            result = bulk_create_subscriptions!
            broadcast(:ok, result)
          rescue StandardError => e
            form.errors.add(:base, e.message)
            broadcast(:invalid)
          end

          private

          def bulk_create_subscriptions!
            # Extract and validate emails
            email_data = form.extract_emails_with_validation
            valid_emails = email_data[:valid]
            invalid_emails = email_data[:invalid]
            csv_error = email_data[:csv_error]
            
            # If CSV had encoding/parsing errors
            if csv_error.present?
              form.errors.add(:bulk_emails_file, csv_error)
              return broadcast(:invalid)
            end
            
            # If no emails found at all (nothing extracted from text or CSV)
            if valid_emails.empty? && invalid_emails.empty?
              form.errors.add(:bulk_emails_text, I18n.t('no_valid_emails_found', scope: "decidim.admin.bulletin.lists.subscriptions.form"))
              return broadcast(:invalid)
            end
            
            # If all extracted emails are invalid
            if valid_emails.empty? && invalid_emails.present?
              invalid_preview = invalid_emails.first(5).join(", ")
              invalid_preview += "..." if invalid_emails.size > 5
              form.errors.add(:bulk_emails_text, I18n.t('all_emails_invalid', 
                                                         scope: "decidim.admin.bulletin.lists.subscriptions.form",
                                                         count: invalid_emails.size,
                                                         examples: invalid_preview))
              return broadcast(:invalid)
            end
            
            # Use optimized bulk import service for better performance
            bulk_import_service = Decidim::Bulletin::BulkSubscriptionImportService.new(list, batch_size: 1000)
            
            result = bulk_import_service.import_emails(valid_emails, true) # Admin-created subscriptions auto-accept GDPR
            
            # Add information about invalid emails to the result
            result[:invalid_emails] = invalid_emails
            result[:invalid_count] = invalid_emails.size
            
            result
          end
        end
      end
    end
  end
end