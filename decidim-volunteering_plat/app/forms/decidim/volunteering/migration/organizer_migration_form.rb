# frozen_string_literal: true

module Decidim
  module Volunteering
    module Migration
      class OrganizerMigrationForm < Decidim::Form
        include ActiveModel::Validations::Callbacks
        include Decidim::HasUploadValidations
        include Decidim::VolunteeringPlat::DataFormattingHelper
        include Decidim::VolunteeringPlat::UserHelper
        include Decidim::Volunteering::UserValidationHelper

        # User attributes from registration
        attribute :first_name, String
        attribute :last_name, String
        attribute :email, String
        attribute :phone_number, String
        attribute :organizer_phone_number, String
        attribute :tos_agreement, Boolean
        attribute :newsletter, Boolean
        attribute :presidential_agreement, Boolean
        attribute :rodo, Boolean

        # Institution attributes
        attribute :institution, Decidim::Volunteering::Institutions::InstitutionForm

        attr_accessor :social_media_labels, :social_media_urls

        validates :tos_agreement, acceptance: true
        validates :presidential_agreement, acceptance: true
        # rodo is optional - users can choose not to receive newsletters
        validates :first_name, presence: true
        validates :last_name, presence: true
        validates :phone_number, presence: true
        validates :email, presence: true
        validates :organizer_phone_number, presence: true, phone: true
        validates :regon, presence: true
        validates :krs, krs: true

        before_validation :normalize_organizer_phone_number
        validates :contact_email, presence: true
        validates :description, translatable_presence: true
        validate :validate_institution

        # Delegate institution attributes to the nested institution form
        delegate :is_branch, :name, :short_name, :email, :phone_number, :website,
                 :street_name, :building_no, :apartment_no, :postal_code, :city,
                 :logo, :nip, :krs, :regon, :legal_form, :description, :video,
                 :social_media, :contact_email, :contact_phone, :contact_additional_info,
                 :faq_about_us, :faq_mission_values, :faq_volunteers_role,
                 :faq_what_makes_us_unique, :faq_volunteers_support,
                 :is_branch=, :name=, :short_name=, :email=, :phone_number=, :website=,
                 :street_name=, :building_no=, :apartment_no=, :postal_code=, :city=,
                 :logo=, :nip=, :krs=, :regon=, :legal_form=, :description=, :video=,
                 :social_media=, :contact_email=, :contact_phone=, :contact_additional_info=,
                 :faq_about_us=, :faq_mission_values=, :faq_volunteers_role=,
                 :faq_what_makes_us_unique=, :faq_volunteers_support=,
                 to: :institution, allow_nil: true

        # Handle translatable attribute methods dynamically
        def method_missing(method_name, *args, &)
          # Check if this is a translatable attribute method (e.g., description_pl, faq_about_us_en)
          if method_name.to_s.match?(/^(description|faq_about_us|faq_mission_values|faq_volunteers_role|faq_what_makes_us_unique|faq_volunteers_support|contact_additional_info)(_\w{2})?[=]?$/)
            if institution&.respond_to?(method_name)
              institution.public_send(method_name, *args, &)
            else
              super
            end
          else
            super
          end
        end

        def respond_to_missing?(method_name, include_private = false)
          # Check if this is a translatable attribute method
          if method_name.to_s.match?(/^(description|faq_about_us|faq_mission_values|faq_volunteers_role|faq_what_makes_us_unique|faq_volunteers_support|contact_additional_info)(_\w{2})?[=]?$/)
            institution&.respond_to?(method_name, include_private) || super
          else
            super
          end
        end

        def initialize(attributes = nil)
          super
          institution_attrs = attributes[:institution] || {}

          # Extract social media attributes separately
          social_media_labels = attributes.delete(:social_media_labels) || []
          social_media_urls = attributes.delete(:social_media_urls) || []

          # Ensure they are arrays
          social_media_labels = Array(social_media_labels)
          social_media_urls = Array(social_media_urls)

          # Create the institution form
          self.institution = Decidim::Volunteering::Institutions::InstitutionForm.new(institution_attrs)

          # Set the social media attributes after initialization
          institution.social_media_labels = social_media_labels
          institution.social_media_urls = social_media_urls
        end

        def user
          @user ||= context[:current_user]
        end

        def migrated_user_data
          @migrated_user_data ||= user.volunteering_user_additional_data
        end

        def map_model(model)
          # Populate user data from current user's additional data
          additional_data = user.volunteering_user_additional_data
          self.first_name = "" # Allow user to input manually during migration
          self.last_name = "" # Allow user to input manually during migration
          self.email = user.email
          self.organizer_phone_number = additional_data&.phone_number || ""

          # If the user already has an associated institution, populate form with its data
          if model&.institution.present?
            institution = model.institution
            institution_attrs = {
              name: institution.name,
              short_name: institution.short_name,
              email: institution.email,
              phone_number: institution.phone_number,
              website: institution.website,
              street_name: institution.street_name,
              building_no: institution.building_no,
              apartment_no: institution.apartment_no,
              postal_code: institution.postal_code,
              city: institution.city,
              nip: institution.nip,
              krs: institution.krs,
              regon: institution.regon,
              legal_form: institution.legal_form,
              description: institution.description,
              contact_email: institution.contact_email,
              contact_phone: institution.contact_phone,
              is_branch: false
            }
            self.institution = Decidim::Volunteering::Institutions::InstitutionForm.new(institution_attrs)
          else
            # Create empty institution form for new migrations
            self.institution = Decidim::Volunteering::Institutions::InstitutionForm.new({ is_branch: false })
          end

          # tos_agreement is always false by default for new migrations
          self.tos_agreement = false
          self.newsletter = false
        end

        def social_media_labels
          @social_media_labels ||= []
        end

        def social_media_urls
          @social_media_urls ||= []
        end

        private

        def normalize_organizer_phone_number
          self.organizer_phone_number = organizer_phone_number&.gsub(/[\s\-]/, "")
        end

        def validate_institution
          return if institution.blank?

          return if institution.valid?

          institution.errors.each do |error|
            # Add REGON errors directly to the regon field for proper display
            if error.attribute == :regon
              errors.add(:regon, error.message)
            else
              errors.add(:institution, error.full_message)
            end
          end
        end
      end
    end
  end
end
