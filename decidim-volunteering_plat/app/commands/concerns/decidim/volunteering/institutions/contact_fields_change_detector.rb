# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module ContactFieldsChangeDetector
        extend ActiveSupport::Concern
        
        included do
          include Decidim::VolunteeringPlat::DataFormattingHelper
        end

        private

        # Contact fields that can be updated without requiring admin verification
        CONTACT_ONLY_FIELDS = %w[contact_email contact_phone contact_additional_info].freeze

        # Check if only contact fields have changed between form and current institution
        # @param form [Decidim::Form] The form with new values
        # @param institution [Institution] The current institution
        # @return [Boolean] true if only contact fields changed, false otherwise
        def only_contact_fields_changed?(form, institution)
          # Get all form attributes that could be changed
          all_form_attributes = extract_form_attributes(form)
          
          # Compare each non-contact field to see if it changed
          non_contact_fields = all_form_attributes.keys - CONTACT_ONLY_FIELDS
          
          non_contact_fields.each do |field|
            form_value = normalize_field_value(all_form_attributes[field])
            current_value = normalize_field_value(institution.public_send(field))
            
            # If any non-contact field changed, return false
            return false if form_value != current_value
          end
          
          # Check if at least one contact field actually changed
          contact_fields_changed = CONTACT_ONLY_FIELDS.any? do |field|
            form_value = normalize_field_value(all_form_attributes[field])
            current_value = normalize_field_value(institution.public_send(field))
            form_value != current_value
          end
          
          contact_fields_changed
        end

        private

        # Extract all relevant form attributes that could be updated
        def extract_form_attributes(form)
          {
            'name' => form.name,
            'short_name' => form.short_name, 
            'description' => form.description,
            'email' => form.email,
            'phone_number' => normalize_phone_number(form.phone_number),
            'website' => form.website,
            'street_name' => form.street_name,
            'building_no' => form.building_no,
            'apartment_no' => form.apartment_no,
            'postal_code' => normalize_zip_code(form.postal_code),
            'city' => form.city,
            'nip' => form.nip,
            'krs' => form.krs,
            'regon' => form.regon,
            'is_branch' => form.is_branch,
            'legal_form' => form.legal_form,
            'video' => form.video,
            'contact_email' => form.contact_email,
            'contact_phone' => normalize_phone_number(form.contact_phone),
            'contact_additional_info' => form.contact_additional_info,
            'faq_about_us' => form.faq_about_us,
            'faq_mission_values' => form.faq_mission_values,
            'faq_volunteers_role' => form.faq_volunteers_role,
            'faq_what_makes_us_unique' => form.faq_what_makes_us_unique,
            'faq_volunteers_support' => form.faq_volunteers_support,
            'social_media' => form.social_media || {}
          }
        end

        # Normalize field values for comparison (handle nil, empty strings, etc.)
        def normalize_field_value(value)
          case value
          when String
            value.presence&.strip
          when Hash
            value.presence || {}
          when NilClass
            nil
          else
            value
          end
        end
      end
    end
  end
end