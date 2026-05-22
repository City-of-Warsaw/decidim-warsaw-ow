# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        module InstitutionVersionsHelper
          def institution_version_diff(current_institution_or_version, previous_version)
            return {} if previous_version.blank?

            # Try to use object_changes if available (more accurate for recent changes)
            if previous_version.respond_to?(:object_changes) && previous_version.object_changes.present?
              diff = parse_object_changes(previous_version.object_changes)
              
              # Add logo comparison if there's logo data in version attributes
              # Check both 'additional_data' attribute and reified meta
              logo_meta = if previous_version.respond_to?(:additional_data) && previous_version.additional_data.present?
                previous_version.additional_data
              elsif previous_version.respond_to?(:meta) && previous_version.meta.present? && previous_version.meta["additional_data"].present?
                previous_version.meta["additional_data"]
              else
                nil
              end
              
              if logo_meta.present?
                current_logo = if current_institution_or_version.respond_to?(:logo)
                  {
                    "logo_attached" => current_institution_or_version.logo.attached?,
                    "logo_filename" => current_institution_or_version.logo.attached? ? current_institution_or_version.logo.filename.to_s : nil
                  }
                else
                  { "logo_attached" => false, "logo_filename" => nil }
                end
                
                if logos_different?(current_logo, logo_meta)
                  diff["logo_info"] = {
                    current: current_logo,
                    previous: logo_meta
                  }
                end
              end
              
              return diff
            end

            # Fallback to full object comparison
            current_data = if current_institution_or_version.is_a?(Hash)
              current_institution_or_version
            elsif current_institution_or_version.respond_to?(:name) # It's an institution
              institution_to_version_data(current_institution_or_version)
            else # It's a version
              institution_version_data(current_institution_or_version)
            end
            
            previous_data = institution_version_data(previous_version)

            diff = {}
            
            current_data.each do |key, current_value|
              previous_value = previous_data[key]
              
              # Special comparison logic for logo_info
              if key == "logo_info"
                if logos_different?(current_value, previous_value)
                  diff[key] = {
                    current: current_value,
                    previous: previous_value
                  }
                end
              elsif current_value != previous_value
                diff[key] = {
                  current: current_value,
                  previous: previous_value
                }
              end
            end

            diff
          end

          def parse_object_changes(object_changes)
            return {} unless object_changes.present?
            
            begin
              # Parse YAML changes
              changes = if object_changes.is_a?(String)
                YAML.safe_load(object_changes) || {}
              elsif object_changes.is_a?(Hash)
                object_changes
              else
                {}
              end
              
              diff = {}
              changes.each do |field, values|
                # Skip fields we don't want to compare
                next if %w[status updated_at verification_date verification_comment verifier_id].include?(field)
                
                if values.is_a?(Array) && values.size == 2
                  diff[field] = {
                    previous: values[0],
                    current: values[1]
                  }
                end
              end
              
              diff
            rescue => e
              Rails.logger.error "Error parsing object_changes: #{e.message}"
              {}
            end
          end

          def institution_version_data(version_or_institution)
            if version_or_institution.is_a?(Decidim::Volunteering::Institutions::Institution)
              institution_to_version_data(version_or_institution)
            else
              version_object_to_data(version_or_institution)
            end
          end

          def institution_to_version_data(institution)
            logo_info = if institution.logo.attached?
              {
                "logo_attached" => true,
                "logo_filename" => institution.logo.filename.to_s
              }
            else
              {
                "logo_attached" => false,
                "logo_filename" => nil
              }
            end
            
            {
              "name" => institution.name,
              "short_name" => institution.short_name,
              "description" => institution.description,
              "email" => institution.email,
              "phone_number" => institution.phone_number,
              "website" => institution.website,
              "street_name" => institution.street_name,
              "building_no" => institution.building_no,
              "apartment_no" => institution.apartment_no,
              "postal_code" => institution.postal_code,
              "city" => institution.city,
              "nip" => institution.nip,
              "krs" => institution.krs,
              "regon" => institution.regon,
              "is_branch" => institution.is_branch,
              "legal_form" => institution.legal_form,
              "video" => institution.video,
              "social_media" => institution.social_media,
              "logo_info" => logo_info,
              "contact_email" => institution.contact_email,
              "contact_phone" => institution.contact_phone,
              "contact_additional_info" => institution.contact_additional_info,
              "faq_about_us" => institution.faq_about_us,
              "faq_mission_values" => institution.faq_mission_values,
              "faq_volunteers_role" => institution.faq_volunteers_role,
              "faq_what_makes_us_unique" => institution.faq_what_makes_us_unique,
              "faq_volunteers_support" => institution.faq_volunteers_support
            }
          end

          def version_object_to_data(version)
            return {} unless version.object.present?
            
            begin
              # Check if object is already a Hash (new versions) or a YAML string (old versions)
              raw_data = if version.object.is_a?(Hash)
                version.object
              elsif version.object.is_a?(String)
                YAML.safe_load(version.object) || {}
              else
                Rails.logger.warn "Unexpected version.object type: #{version.object.class} for version #{version.id}"
                {}
              end
              
              # Extract logo info from additional_data attribute or fallback methods
              logo_info = if version.respond_to?(:additional_data) && version.additional_data.present?
                version.additional_data
              elsif version.respond_to?(:meta) && version.meta.present? && version.meta["additional_data"].present?
                version.meta["additional_data"]
              elsif raw_data["logo_info"].present?
                raw_data["logo_info"]
              else
                {
                  "logo_attached" => false,
                  "logo_filename" => nil
                }
              end
              
              # Extract only the fields we want to compare
              {
                "name" => raw_data["name"],
                "short_name" => raw_data["short_name"],
                "description" => raw_data["description"],
                "email" => raw_data["email"],
                "phone_number" => raw_data["phone_number"],
                "website" => raw_data["website"],
                "street_name" => raw_data["street_name"],
                "building_no" => raw_data["building_no"],
                "apartment_no" => raw_data["apartment_no"],
                "postal_code" => raw_data["postal_code"],
                "city" => raw_data["city"],
                "nip" => raw_data["nip"],
                "krs" => raw_data["krs"],
                "regon" => raw_data["regon"],
                "is_branch" => raw_data["is_branch"],
                "legal_form" => raw_data["legal_form"],
                "video" => raw_data["video"],
                "social_media" => raw_data["social_media"],
                "logo_info" => logo_info,
                "contact_email" => raw_data["contact_email"],
                "contact_phone" => raw_data["contact_phone"],
                "contact_additional_info" => raw_data["contact_additional_info"],
                "faq_about_us" => raw_data["faq_about_us"],
                "faq_mission_values" => raw_data["faq_mission_values"],
                "faq_volunteers_role" => raw_data["faq_volunteers_role"],
                "faq_what_makes_us_unique" => raw_data["faq_what_makes_us_unique"],
                "faq_volunteers_support" => raw_data["faq_volunteers_support"]
              }
            rescue Psych::SyntaxError => e
              Rails.logger.error "Failed to parse YAML for version #{version.id}: #{e.message}"
              {}
            rescue => e
              Rails.logger.error "Unexpected error parsing version #{version.id}: #{e.message}"
              {}
            end
          end

          def format_version_value(key, value, context = :unknown)
            case key
            when "description", "faq_about_us", "faq_mission_values", "faq_volunteers_role", "faq_what_makes_us_unique", "faq_volunteers_support", "contact_additional_info"
              format_multilingual_field(value)
            when "social_media"
              # Sparsuj JSON jeśli to string
              parsed_value = if value.is_a?(String) && value.present?
                begin
                  JSON.parse(value)
                rescue JSON::ParserError
                  {}
                end
              elsif value.is_a?(Hash)
                value
              else
                {}
              end
              
              if parsed_value.is_a?(Hash) && parsed_value.any?
                parsed_value.map { |platform, url| "#{platform}: #{url}" }.join("<br>").html_safe
              else
                t("decidim.volunteering.admin.version_diff.empty_value")
              end
            when "logo_info"
              if value.is_a?(Hash)
                logo_attached = value["logo_attached"] || value[:logo_attached]
                filename = value["logo_filename"] || value[:logo_filename]
                
                if logo_attached == true
                  # For current logo, show current institution's logo
                  if context == :current && @institution && @institution.logo.attached? && @institution.logo.url.present?
                    content_tag(:div, class: "logo-info d-flex align-items-center") do
                      image_content = begin
                        content_tag(:div, class: "logo-preview me-2", style: "width: 80px; height: 80px; border: 1px solid #dee2e6; border-radius: 4px; overflow: hidden; display: flex; align-items: center; justify-content: center; background: white;") do
                          image_tag(@institution.logo.url, style: "max-width: 100%; max-height: 100%; object-fit: contain;", alt: "Logo")
                        end
                      rescue => e
                        Rails.logger.error "Error displaying logo: #{e.message}"
                        content_tag(:div, class: "logo-placeholder me-2 d-flex align-items-center justify-content-center", style: "width: 80px; height: 80px; background-color: #f8f9fa; border: 1px solid #dee2e6; border-radius: 4px;") do
                          content_tag(:i, "", class: "icon icon-image text-muted")
                        end
                      end
                      
                      text_content = content_tag(:div) do
                        content_tag(:div, class: "d-flex align-items-center") do
                          content_tag(:i, "", class: "icon icon-image me-1") +
                          content_tag(:span, t("decidim.volunteering.admin.version_diff.logo_attached"), class: "text-success")
                        end
                      end
                      
                      image_content + text_content
                    end
                  # For previous logo, show previous institution's logo
                  elsif context == :previous && @previous_version && @previous_version.logo.attached? && @previous_version.logo.url.present?
                    content_tag(:div, class: "logo-info d-flex align-items-center") do
                      image_content = begin
                        content_tag(:div, class: "logo-preview me-2", style: "width: 80px; height: 80px; border: 1px solid #dee2e6; border-radius: 4px; overflow: hidden; display: flex; align-items: center; justify-content: center; background: white;") do
                          image_tag(@previous_version.logo.url, style: "max-width: 100%; max-height: 100%; object-fit: contain;", alt: "Previous Logo")
                        end
                      rescue => e
                        Rails.logger.error "Error displaying previous logo: #{e.message}"
                        content_tag(:div, class: "logo-placeholder me-2 d-flex align-items-center justify-content-center", style: "width: 80px; height: 80px; background-color: #f8f9fa; border: 1px solid #dee2e6; border-radius: 4px;") do
                          content_tag(:i, "", class: "icon icon-image text-muted")
                        end
                      end
                      
                      text_content = content_tag(:div) do
                        content_tag(:div, class: "d-flex align-items-center") do
                          content_tag(:i, "", class: "icon icon-image me-1") +
                          content_tag(:span, t("decidim.volunteering.admin.version_diff.logo_attached"), class: "text-success")
                        end
                      end
                      
                      image_content + text_content
                    end
                  else
                    # Logo attached but can't display (no access to institution object)
                    content_tag(:div, class: "logo-info text-muted") do
                      content_tag(:i, "", class: "icon icon-image me-1") +
                      content_tag(:span, t("decidim.volunteering.admin.version_diff.logo_attached_no_preview"))
                    end
                  end
                else
                  content_tag(:div, class: "logo-info text-muted") do
                    content_tag(:i, "", class: "icon icon-image-slash me-1") +
                    content_tag(:span, t("decidim.volunteering.admin.version_diff.no_logo"))
                  end
                end
              else
                content_tag(:div, class: "logo-info text-muted") do
                  content_tag(:i, "", class: "icon icon-image-slash me-1") +
                  content_tag(:span, t("decidim.volunteering.admin.version_diff.no_logo"))
                end
              end
            when "is_branch"
              value ? t("decidim.admin.institutions.common.branch_institution") : t("decidim.admin.institutions.common.main_institution")
            else
              value.present? ? h(value.to_s) : t("decidim.volunteering.admin.version_diff.empty_value")
            end
          end

          def format_multilingual_field(value)
            if value.is_a?(Hash)
              formatted_parts = []
              value.each do |lang, text|
                next if text.blank?
                lang_name = case lang
                           when "pl" then "Polski"
                           when "en" then "English"
                           else lang.upcase
                           end
                formatted_text = simple_format(text)
                formatted_parts << "<strong>#{lang_name}:</strong><br>#{formatted_text}"
              end
              
              if formatted_parts.any?
                formatted_parts.join("<hr class='my-2'>").html_safe
              else
                t("decidim.volunteering.admin.version_diff.empty_value")
              end
            elsif value.is_a?(String)
              # Try to parse as JSON
              begin
                parsed = JSON.parse(value)
                if parsed.is_a?(Hash)
                  format_multilingual_field(parsed)
                else
                  value.present? ? simple_format(value) : t("decidim.volunteering.admin.version_diff.empty_value")
                end
              rescue JSON::ParserError
                value.present? ? simple_format(value) : t("decidim.volunteering.admin.version_diff.empty_value")
              end
            else
              value.present? ? simple_format(value.to_s) : t("decidim.volunteering.admin.version_diff.empty_value")
            end
          end

          def institution_field_label(field_name)
            case field_name
            when "name"
              t("activemodel.attributes.institution.name")
            when "short_name"
              t("activemodel.attributes.institution.short_name")
            when "description"
              t("activemodel.attributes.institution.description")
            when "email"
              t("activemodel.attributes.institution.email")
            when "phone_number"
              t("activemodel.attributes.institution.phone_number")
            when "website"
              t("activemodel.attributes.institution.website")
            when "street_name"
              t("activemodel.attributes.institution.street_name")
            when "building_no"
              t("activemodel.attributes.institution.building_no")
            when "apartment_no"
              t("activemodel.attributes.institution.apartment_no")
            when "postal_code"
              t("activemodel.attributes.institution.postal_code")
            when "city"
              t("activemodel.attributes.institution.city")
            when "nip"
              t("activemodel.attributes.institution.nip")
            when "krs"
              t("activemodel.attributes.institution.krs")
            when "regon"
              t("activemodel.attributes.institution.regon")
            when "is_branch"
              t("activemodel.attributes.institution.is_branch")
            when "legal_form"
              t("activemodel.attributes.institution.legal_form")
            when "video"
              t("activemodel.attributes.institution.video")
            when "social_media"
              t("activemodel.attributes.institution.social_media")
            when "logo_info"
              t("activemodel.attributes.institution.logo", default: "Logo")
            when "contact_email"
              t("activemodel.attributes.institution.contact_email")
            when "contact_phone"
              t("activemodel.attributes.institution.contact_phone")
            when "contact_additional_info"
              t("activemodel.attributes.institution.contact_additional_info")
            when "faq_about_us"
              t("activemodel.attributes.institution.faq_about_us")
            when "faq_mission_values"
              t("activemodel.attributes.institution.faq_mission_values")
            when "faq_volunteers_role"
              t("activemodel.attributes.institution.faq_volunteers_role")
            when "faq_what_makes_us_unique"
              t("activemodel.attributes.institution.faq_what_makes_us_unique")
            when "faq_volunteers_support"
              t("activemodel.attributes.institution.faq_volunteers_support")
            else
              field_name.humanize
            end
          end

          private

          def logos_different?(current_logo_info, previous_logo_info)
            # Normalize logo info to ensure consistent comparison
            current_normalized = normalize_logo_info(current_logo_info)
            previous_normalized = normalize_logo_info(previous_logo_info)
            
            # Compare attachment status and filename
            current_attached = current_normalized["logo_attached"]
            previous_attached = previous_normalized["logo_attached"]
            current_filename = current_normalized["logo_filename"]
            previous_filename = previous_normalized["logo_filename"]
            
            # Different if attachment status changed
            return true if current_attached != previous_attached
            
            # If both have attachments, compare filenames
            if current_attached && previous_attached
              return current_filename != previous_filename
            end
            
            false
          end

          def normalize_logo_info(logo_info)
            return { "logo_attached" => false, "logo_filename" => nil } if logo_info.blank?
            
            if logo_info.is_a?(Hash)
              {
                "logo_attached" => logo_info["logo_attached"] || logo_info[:logo_attached] || false,
                "logo_filename" => logo_info["logo_filename"] || logo_info[:logo_filename]
              }
            else
              { "logo_attached" => false, "logo_filename" => nil }
            end
          end
        end
      end
    end
  end
end
