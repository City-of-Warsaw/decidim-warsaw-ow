# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Encrypts personal data on every offer application and rebuilds the name trigram index.
      # Writes skip validations and callbacks, so a status mailer cannot fire and tags stay in place.
      class EncryptOfferApplications < EncryptProfileAttributes
        def self.step_name
          "offer_applications"
        end

        def self.target_attributes
          Offers::OfferApplication::ENCRYPTED_PERSONAL_ATTRIBUTES
        end

        def self.normalize(attribute, value)
          if Offers::OfferApplication::IDENTITY_DOCUMENT_ATTRIBUTES.include?(attribute.to_sym)
            UserAdditionalData.normalize_identity_document(attribute, value)
          else
            UserAdditionalData.normalize_address_value(value)
          end
        end

        def call
          Offers::NameBlindIndex.blind_index_key
          super
        rescue Offers::NameBlindIndex::MissingKey => error
          raise self.class::MissingEncryptionKeys, error.message
        end

        private

        def pending?(record)
          super || !Offers::NameBlindIndex.current_for?(record)
        end

        def encrypt_record(record)
          assignments = {}
          self.class.target_attributes.each do |attribute|
            next unless attribute_pending?(record, attribute)

            assignments[attribute] = self.class.normalize(attribute, record.public_send(attribute))
          end
          record.update_columns(assignments) if assignments.any?
          Offers::NameBlindIndex.rebuild_for(record)
        end

        def each_record(&block)
          scope = Offers::OfferApplication.all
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
