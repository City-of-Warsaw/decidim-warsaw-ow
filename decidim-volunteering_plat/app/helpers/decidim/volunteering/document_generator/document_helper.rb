# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module DocumentHelper
        # Sanitize and format HTML content for PDF generation
        def sanitize_document_content(content)
          return '' unless content.present?
          
          # Allow basic HTML tags that work well with PDF generation
          allowed_tags = %w[
            h1 h2 h3 h4 h5 h6 
            p br div span 
            strong b em i u 
            ul ol li 
            table thead tbody tr th td
            blockquote
          ]
          
          allowed_attributes = %w[
            class style
          ]
          
          # Sanitize content while preserving allowed HTML tags
          sanitized = ActionController::Base.helpers.sanitize(
            content, 
            tags: allowed_tags, 
            attributes: allowed_attributes
          )
          
          # Ensure proper HTML structure for PDF
          format_html_for_pdf(sanitized)
        end
        
        # Format content specifically for PDF generation
        def format_html_for_pdf(content)
          # Replace common Unicode characters that might not render well in PDF
          content.gsub(/[""]/, '"')
                 .gsub(/['']/, "'")
                 .gsub(/–/, '-')
                 .gsub(/—/, '--')
                 .gsub(/…/, '...')
                 .gsub(/\u00A0/, ' ') # non-breaking space
        end
        
        # Process placeholders in content
        def process_document_placeholders(content, data_snapshot)
          return content unless content.present? && data_snapshot.present?
          
          processed_content = content.dup
          
          data_snapshot.each do |placeholder, value|
            if value.present?
              # Handle HTML entities in replacement values
              safe_value = ERB::Util.html_escape(value.to_s)
              processed_content.gsub!(placeholder, safe_value)
            end
          end
          
          processed_content
        end
        
        # Add organization branding to document header
        def document_header_with_branding(organization)
          content_tag :div, class: 'organization-header' do
            if organization.logo.present?
              concat image_tag(organization.logo.url, class: 'organization-logo', alt: organization.name)
            end
            concat content_tag(:h2, organization.name)
          end
        end
        
        # Format date for document footer
        def document_generation_info
          content_tag :div, class: 'document-footer' do
            concat content_tag(:small, t('decidim.volunteering.document_generator.generated_at'))
            concat ': '
            concat content_tag(:small, l(Time.current, format: :long))
          end
        end
      end
    end
  end
end
