# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Encrypts one group of profile columns on every row.
      # Writes go through Active Record Encryption and skip validations and callbacks,
      # so the profile sync does not copy plaintext into offer applications.
      # Only the columns of this step are written. A later step must not rewrite columns
      # encrypted by an earlier one, because non-deterministic ciphertext changes on every write.
      class EncryptProfileAttributes
        class MissingEncryptionKeys < StandardError; end

        BATCH_SIZE = 1000

        def self.call(dry_run:, limit: nil)
          new(dry_run:, limit:).call
        end

        def initialize(dry_run:, limit:)
          @dry_run = dry_run
          @limit = limit
          @examined = 0
          @encrypted = 0
          @skipped = 0
          @errors = 0
        end

        def call
          raise self.class::MissingEncryptionKeys, missing_keys_message unless encryption_keys_present?

          each_record { |record| process(record) }
          log_summary
          @errors
        end

        private

        def process(record)
          @examined += 1

          if pending?(record)
            encrypt_record(record) unless @dry_run
            @encrypted += 1
          else
            @skipped += 1
          end
        rescue StandardError => error
          @errors += 1
          Rails.logger.error("[personal_data:encrypt] failed record_id=#{record.id} error_class=#{error.class.name}")
        ensure
          log_progress if (@examined % BATCH_SIZE).zero?
        end

        def encrypt_record(record)
          assignments = {}
          self.class.target_attributes.each do |attribute|
            next unless attribute_pending?(record, attribute)

            assignments[attribute] = self.class.normalize(attribute, record.public_send(attribute))
          end
          record.update_columns(assignments)
        end

        def pending?(record)
          self.class.target_attributes.any? { |attribute| attribute_pending?(record, attribute) }
        end

        # A column is pending when it still holds a value that is not the encrypted form we want:
        # a blank string that should become NULL, plaintext, or a value that still needs normalization.
        def attribute_pending?(record, attribute)
          raw = record.read_attribute_before_type_cast(attribute)
          return false if raw.nil?

          value = record.public_send(attribute)
          normalized = self.class.normalize(attribute, value)
          return true if normalized.nil?
          return true unless record.type_for_attribute(attribute.to_s).encrypted?(raw)

          normalized != value
        end

        def each_record(&block)
          scope = UserAdditionalData.all
          if @limit
            scope.order(:id).limit(@limit).each(&block)
          else
            scope.find_each(batch_size: BATCH_SIZE, &block)
          end
        end

        def encryption_keys_present?
          config = ActiveRecord::Encryption.config
          config.primary_key.present? && config.deterministic_key.present? && config.key_derivation_salt.present?
        end

        def missing_keys_message
          "Active Record encryption keys are missing. Set ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY, " \
            "ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY and ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT before running this task."
        end

        def log_progress
          Rails.logger.info(progress_message)
          $stdout.puts(progress_message)
        end

        def log_summary
          Rails.logger.info(summary_message)
          $stdout.puts(summary_message)
        end

        def progress_message
          "[personal_data:encrypt] step=#{self.class.step_name} examined=#{@examined} encrypted=#{@encrypted} skipped=#{@skipped} errors=#{@errors} dry_run=#{@dry_run}"
        end

        def summary_message
          "[personal_data:encrypt] finished #{progress_message.delete_prefix('[personal_data:encrypt] ')}"
        end
      end
    end
  end
end
