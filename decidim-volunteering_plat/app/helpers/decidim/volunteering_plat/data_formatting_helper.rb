# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module DataFormattingHelper

      PHONE_PREFIX = 48.freeze

      def format_phone_number(phone_number)
        return phone_number if phone_number.blank?

        # Remove any non-digit characters for processing
        clean_number = phone_number.gsub(/\D/, "")
        
        # Handle different phone number formats
        case clean_number.length
        when 9
          # Polish mobile number without country code (e.g., "123456789")
          "#{clean_number[0..2]} #{clean_number[3..5]} #{clean_number[6..8]}"
        when 10
          # Some international numbers without country code or with 1-digit country code
          "#{clean_number[0..2]} #{clean_number[3..5]} #{clean_number[6..9]}"
        when 11
          # 2-digit country code + 9-digit number (e.g., Poland +48, Germany +49)
          country_code = clean_number[0..1]
          number_part = clean_number[2..-1]
          "+#{country_code} #{number_part[0..2]} #{number_part[3..5]} #{number_part[6..8]}"
        when 12
          # 3-digit country code + 9-digit number (e.g., Ukraine +380, USA +1xx)
          country_code = clean_number[0..2]
          number_part = clean_number[3..-1]
          "+#{country_code} #{number_part[0..1]} #{number_part[2..4]} #{number_part[5..8]}"
        when 13
          # 4-digit country code or longer numbers
          country_code = clean_number[0..3]
          number_part = clean_number[4..-1]
          "+#{country_code} #{number_part[0..2]} #{number_part[3..5]} #{number_part[6..-1]}"
        else
          # Other cases - return original format with + if it looks like international number
          if clean_number.length >= 10
            "+#{clean_number}"
          else
            phone_number
          end
        end
      end

      def format_street_name(street_name, building_no, apartment_no)
        full_street = "#{street_name} #{building_no}"
        if apartment_no.present?
          full_street += "/#{apartment_no}"
        end
        full_street
      end

      def format_zip_code(zip_code)
        return zip_code if zip_code.blank?

        zip_code.gsub!(/\D/, "")
        return zip_code unless zip_code.length == 5

        "#{zip_code[0..1]}-#{zip_code[2..4]}"
      end

      def strip_phone_number_country_prefix(phone_number)
        return phone_number if phone_number.blank?
        phone_number.gsub!("48", "")
        phone_number
      end

      def normalize_phone_number(phone_number)
        return phone_number if phone_number.blank?
        phone_number.gsub!(/\D/, "")

        phone_number = PHONE_PREFIX.to_s + phone_number if phone_number.length == 9
        phone_number
      end

      def normalize_zip_code(zip_code)
        return zip_code if zip_code.blank?

        zip_code.gsub!(/\D/, "")
        zip_code
      end

      # Formats phone number for export - adds +48 prefix only for Polish numbers without country code
      def format_phone_number_for_export(phone_number)
        return phone_number if phone_number.blank?
        
        # If number already has + prefix, keep it as is (international format)
        return phone_number if phone_number.strip.start_with?('+')
        
        # Remove any non-digit characters for processing (spaces, dashes, etc.)
        clean_number = phone_number.gsub(/\D/, "")
        
        # Add +48 prefix only for Polish numbers without country code
        if clean_number.length == 9
          # 9 digits - likely Polish mobile without country code
          "+48#{clean_number}"
        elsif clean_number.length == 11 && clean_number.start_with?('48')
          # 11 digits starting with 48 - Polish number with country code
          "+#{clean_number}"
        else
          # Other cases - keep original format (might be international number)
          phone_number
        end
      end
    end
  end
end
