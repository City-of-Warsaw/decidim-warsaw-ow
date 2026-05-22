# frozen_string_literal: true

module Decidim
  module Volunteering
    module Registration
      class InstitutionRegistrationForm < UserRegistrationForm

        def initialize(attributes = nil)
          super
          institution_attrs = attributes[:institution] || {}
          
          # Extract social media attributes separately
          social_media_labels = institution_attrs.delete(:social_media_labels) || []
          social_media_urls = institution_attrs.delete(:social_media_urls) || []
          
          # Ensure they are arrays
          social_media_labels = Array(social_media_labels)
          social_media_urls = Array(social_media_urls)

          # Create the institution form
          self.institution = Decidim::Volunteering::Institutions::InstitutionForm.new(institution_attrs)
          
          # Set the social media attributes after initialization
          self.institution.social_media_labels = social_media_labels
          self.institution.social_media_urls = social_media_urls
        end

        include Decidim::HasUploadValidations

        attribute :account_type, String, default: Decidim::VolunteeringPlat.role("organizer")
        attribute :institution, Decidim::Volunteering::Institutions::InstitutionForm
        attribute :organizer_phone_number, String
        attribute :tos_agreement, Boolean
        attribute :presidential_agreement, Boolean
        attribute :rodo, Boolean

        validates :tos_agreement, acceptance: true
        validates :presidential_agreement, acceptance: true
        validates :account_type, presence: true
        validate :validate_institution

        # Log validation errors if validation fails
        def valid?(*args)
          result = super
          unless result
            log_validation_errors
          end
          result
        end

        private

        def validate_institution
          return if institution.blank?
          
          unless institution.valid?
            institution.errors.each do |error|
              errors.add(:institution, error.full_message)
            end
          end
        end

        def log_validation_errors
          log_path = Rails.root.join("log", "institution_registration_form_validation.log")
          File.open(log_path, "a") do |f|
            f.puts "[#{Time.current}] Validation failed:"
            errors.full_messages.each do |msg|
              f.puts "  - #{msg}"
            end
            f.puts "---"
          end
        rescue => e
          Rails.logger.error "Failed to log validation errors: #{e.message}"
        end

      end
    end
  end
end
