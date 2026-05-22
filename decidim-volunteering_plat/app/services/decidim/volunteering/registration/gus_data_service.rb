# frozen_string_literal: true

module Decidim
  module Volunteering
    module Registration
      # Service responsible for fetching organization data from GUS (Główny Urząd Statystyczny)
      # using the GusBir1 gem
      class GusDataService
        # Result object for GUS API responses
        class Result
          attr_reader :success, :data, :error

          def initialize(success:, data: nil, error: nil)
            @success = success
            @data = data
            @error = error
          end

          def success?
            @success
          end

          def failure?
            !@success
          end
        end

        # Fetches organization data from GUS by REGON number
        #
        # @param regon [String] REGON number of the organization
        # @return [Result] Result object containing success status and data or error
        def self.fetch_by_regon(regon)
          new.fetch_by_regon(regon)
        end

        def fetch_by_regon(regon)
          return Result.new(success: false, error: "REGON number is required") if regon.blank?

          Rails.logger.info "Fetching GUS data for REGON: #{regon}"

          begin
            gus_data = fetch_from_gus_api(regon)

            unless gus_data&.to_h&.has_key?("ErrorCode")
              # Check if this is a JDG (contains fiz_ fields instead of praw_ fields)
              if contains_jdg_fields?(gus_data)
                return Result.new(success: false, error: "JDG (Jednostka Działalności Gospodarczej) nie może rejestrować się jako organizacja. Zgodnie z ustawą o działalności pożytku publicznego i o wolontariacie, wolontariat jest wyłączony z działalności gospodarczej.")
              end

              # Check if required organization fields are present
              unless contains_required_organization_fields?(gus_data)
                return Result.new(success: false, error: "Brakuje wymaganych danych organizacyjnych w odpowiedzi GUS. Upewnij się, że podany REGON należy do organizacji, a nie osoby fizycznej prowadzącej działalność gospodarczą.")
              end

              formatted_data = format_gus_data(gus_data, regon)
              Result.new(success: true, data: formatted_data)
            else
              Result.new(success: false, error: "No data found for given REGON")
            end
          rescue => e
            Rails.logger.error "GUS API error: #{e.message}"
            Result.new(success: false, error: "API connection error")
          end
        end

        private

        def fetch_from_gus_api(regon)
          GusBir1.production = Rails.application.secrets.gus[:production]
          GusBir1.client_key = Rails.application.secrets.gus[:client_key]

          response = GusBir1.find_and_get_full_data(regon: regon)

          response.respond_to?(:first) && response.first ? response.first : nil
        end

        def format_gus_data(gus_data, original_regon)
          return {} unless gus_data

          # GUS API returns GusBir1::Response::FullData object that parses XML
          # and provides access to data through hash-like interface
          {
            name: extract_gus_field(gus_data, 'praw_nazwa'),
            short_name: extract_gus_field(gus_data, 'praw_nazwaSkrocona'),
            nip: extract_gus_field(gus_data, 'praw_nip'),
            krs: extract_gus_field(gus_data, 'praw_numerWrejestrzeEwidencji'),
            regon: original_regon, # Use the original REGON instead of praw_regon14
            street_name: extract_gus_field(gus_data, 'praw_adSiedzUlica_Nazwa'),
            building_no: extract_gus_field(gus_data, 'praw_adSiedzNumerNieruchomosci'),
            apartment_no: extract_gus_field(gus_data, 'praw_adSiedzNumerLokalu'),
            postal_code: format_postal_code(extract_gus_field(gus_data, 'praw_adSiedzKodPocztowy')),
            city: extract_gus_field(gus_data, 'praw_adSiedzMiejscowosc_Nazwa'),
            legal_form: format_legal_form(gus_data),
            email: extract_gus_field(gus_data, 'praw_adresEmail'),
            phone_number: format_phone_number(extract_gus_field(gus_data, 'praw_numerTelefonu')),
            website: format_website_url(extract_gus_field(gus_data, 'praw_adresStronyinternetowej'))
          }
        end

        # Extracts field value from GUS FullData response object
        def extract_gus_field(gus_response, field_name)
          return nil unless gus_response
          
          # Try hash-like access first
          if gus_response.respond_to?(:[])
            value = gus_response[field_name]
            return clean_value(value) if value.present?
          end
          
          # Try method access (some gems provide dynamic methods)
          if gus_response.respond_to?(field_name)
            value = gus_response.send(field_name)
            return clean_value(value) if value.present?
          end
          
          # Try to access parsed XML data if response has body
          if gus_response.respond_to?(:body)
            parsed_data = parse_xml_body(gus_response.body)
            value = parsed_data[field_name]
            return clean_value(value) if value.present?
          end
          
          nil
        end

        # Cleans and formats the value from GUS response
        def clean_value(value)
          return nil if value.blank?
          
          cleaned = value.to_s.strip
          # Return nil for empty XML tags
          cleaned.empty? ? nil : cleaned
        end

        # Parses XML body to extract field values
        def parse_xml_body(xml_body)
          return {} unless xml_body
          
          # Simple XML parsing - extract values between tags
          data = {}
          xml_body.scan(/<(\w+)>([^<]*)<\/\1>/) do |tag, value|
            data[tag] = value.strip if value.present?
          end
          data
        end

        # Formats postal code from GUS format (e.g., "00252" -> "00-252")
        def format_postal_code(postal_code)
          return nil if postal_code.blank?
          
          code = postal_code.to_s.strip
          return code if code.length != 5
          
          "#{code[0..1]}-#{code[2..4]}"
        end

        # Formats phone number from GUS format
        def format_phone_number(phone_number)
          return nil if phone_number.blank?
          
          number = phone_number.to_s.strip
          return number if number.length <= 7
          
          # Add area code if missing (assuming Warsaw area code 22)
          number.length == 7 ? "22#{number}" : number
        end

        # Formats website URL to ensure it has proper protocol
        def format_website_url(website)
          return nil if website.blank?
          
          url = website.to_s.strip
          return nil if url.empty?
          
          # If URL doesn't start with http:// or https://, add https:// as default
          # User can manually change to http:// later if needed
          unless url.match?(/\Ahttps?:\/\//)
            url = "https://#{url}"
          end
          
          url
        end

        # Formats legal form - returns only the basic legal form (first line only)
        def format_legal_form(gus_data)
          # Return only the basic legal form without additional details
          podstawowa_forma = extract_gus_field(gus_data, 'praw_podstawowaFormaPrawna_Nazwa')
          podstawowa_forma || ""
        end

        # Checks if GUS response contains JDG fields (fiz_ prefixed fields)
        # JDG data has different structure than organization data
        def contains_jdg_fields?(gus_data)
          return false unless gus_data

          jdg_fields = ['fiz_nazwa', 'fiz_nazwaSkrocona', 'fiz_regon9']
          
          # Check if any JDG-specific fields are present and have values
          jdg_fields.any? do |field|
            value = extract_gus_field(gus_data, field)
            value.present?
          end
        end

        # Checks if GUS response contains required organization fields (praw_ prefixed fields)
        # These fields should be present for proper organizations
        def contains_required_organization_fields?(gus_data)
          return false unless gus_data

          required_fields = ['praw_nazwa', 'praw_podstawowaFormaPrawna_Nazwa']
          
          # Check if required organization fields are present and have values
          required_fields.all? do |field|
            value = extract_gus_field(gus_data, field)
            value.present?
          end
        end

        # Formats date from GUS format (YYYY-MM-DD) to readable format
        def format_date(date_string)
          return nil if date_string.blank?
          
          begin
            Date.parse(date_string.to_s).strftime("%d.%m.%Y")
          rescue ArgumentError
            date_string.to_s  # Return original if parsing fails
          end
        end
      end
    end
  end
end
