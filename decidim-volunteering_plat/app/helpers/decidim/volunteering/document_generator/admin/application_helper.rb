# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Helper methods for the document generator admin area
        module ApplicationHelper
          include Decidim::Volunteering::Offers::Admin::ApplicationHelper

          # Format file size in human-readable format
          def human_file_size(bytes)
            return "0 B" if bytes.zero?

            units = %w[B KB MB GB TB]
            base = 1024
            exponent = (Math.log(bytes) / Math.log(base)).floor

            size = bytes / (base ** exponent)
            unit = units[exponent]

            "#{size.round(1)} #{unit}"
          end

          # Highlights placeholders in template content for preview
          def highlight_placeholders(text)
            return text unless text.present?

            text.gsub(/\[[^\]]+\]/) do |placeholder|
              "<span class='highlight-placeholder'>#{placeholder}</span>"
            end.html_safe
          end

          # Returns formatted template version info
          def template_version_info(template)
            template_version = template.template_version || 1
            if template_version > 1
              "v#{template_version}"
            else
              ""
            end
          end

          # Returns template versions history
          def template_versions_count(template)
            template.all_versions.count
          end

          # Checks if template has older versions with generated documents
          def template_has_documents_in_older_versions?(template)
            return false unless version > 1
            return false unless template.template_hash.present?

            template.all_versions.where("version < ?", version).joins(:generated_documents).exists?
          end

          # Helper method to get full name of user from additional data
          def user_full_name(user)
            return I18n.t("unknown_user", scope: "decidim.volunteering.document_generator") unless user

            # Zawsze używaj danych z tabeli decidim_volunteering_user_additional_data
            additional_data = user.additional_data
            if additional_data&.first_name.present? && additional_data&.last_name.present?
              "#{additional_data.first_name} #{additional_data.last_name}".strip
            else
              user.name || I18n.t("unknown_user", scope: "decidim.volunteering.document_generator")
            end
          end
        end
      end
    end
  end
end
