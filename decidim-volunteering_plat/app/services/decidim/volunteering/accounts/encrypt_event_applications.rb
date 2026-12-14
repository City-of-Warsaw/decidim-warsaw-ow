# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Encrypts personal data on every event application.
      # Writes skip validations and callbacks. organization_name and age stay plaintext.
      class EncryptEventApplications < EncryptProfileAttributes
        def self.step_name
          "event_applications"
        end

        def self.target_attributes
          Events::EventApplication::ENCRYPTED_PERSONAL_ATTRIBUTES
        end

        def self.normalize(_attribute, value)
          UserAdditionalData.normalize_address_value(value)
        end

        private

        def each_record(&block)
          scope = Events::EventApplication.all
          if @limit
            scope.order(:id).limit(@limit).each(&block)
          else
            scope.find_each(batch_size: BATCH_SIZE, &block)
          end
        end
      end
    end
  end
end
