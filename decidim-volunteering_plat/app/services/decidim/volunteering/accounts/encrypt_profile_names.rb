# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Encrypts first and last name on every profile and rebuilds the profile name index.
      # Writes skip validations and callbacks, so profile sync does not copy the names again.
      class EncryptProfileNames < EncryptProfileAttributes
        def self.step_name
          "profile_names"
        end

        def self.target_attributes
          UserAdditionalData::PROFILE_NAME_ATTRIBUTES
        end

        def self.normalize(_attribute, value)
          UserAdditionalData.normalize_address_value(value)
        end

        def call
          Offers::NameBlindIndex.blind_index_key
          super
        rescue Offers::NameBlindIndex::MissingKey => error
          raise self.class::MissingEncryptionKeys, error.message
        end

        private

        def pending?(record)
          super || !ProfileNameBlindIndex.current_for?(record)
        end

        def encrypt_record(record)
          assignments = {}
          self.class.target_attributes.each do |attribute|
            next unless attribute_pending?(record, attribute)

            assignments[attribute] = self.class.normalize(attribute, record.public_send(attribute))
          end
          record.update_columns(assignments) if assignments.any?
          ProfileNameBlindIndex.rebuild_for(record)
        end
      end
    end
  end
end
