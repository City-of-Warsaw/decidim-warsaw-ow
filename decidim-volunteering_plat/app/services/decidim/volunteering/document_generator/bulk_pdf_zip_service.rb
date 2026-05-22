# frozen_string_literal: true

require 'zip'

module Decidim
  module Volunteering
    module DocumentGenerator
      # Service for generating ZIP archive with multiple PDF documents
      class BulkPdfZipService
        include ActionView::Helpers
        
        def initialize(documents, context = {})
          @documents = documents
          @context = context
          @controller = context[:controller]
          @organization = context[:organization]
        end
        
        # Generate ZIP archive with PDFs and send as download
        def send_zip_download
          zip_data = generate_zip_archive
          return false unless zip_data
          
          # Increment downloads counter for all documents
          increment_downloads_counters
          
          @controller.send_data(
            zip_data,
            filename: zip_filename,
            type: 'application/zip',
            disposition: 'attachment'
          )
          
          true
        rescue StandardError => e
          Rails.logger.error "ZIP generation failed: #{e.message}"
          Rails.logger.error "Backtrace: #{e.backtrace.join("\n")}"
          false
        end
        
        private
        
        def generate_zip_archive
          zip_buffer = Zip::OutputStream.write_buffer do |zip|
            @documents.each_with_index do |document, index|
              begin
                pdf_data = generate_pdf_for_document(document)
                next unless pdf_data
                
                filename = safe_filename_for_document(document, index)
                zip.put_next_entry(filename)
                zip.write(pdf_data)
                
                Rails.logger.debug "Added PDF to ZIP: #{filename}"
              rescue StandardError => e
                Rails.logger.error "Failed to generate PDF for document #{document.id}: #{e.message}"
                # Continue with other documents even if one fails
                next
              end
            end
          end
          
          zip_buffer.rewind
          zip_buffer.read
        end
        
        def generate_pdf_for_document(document)
          pdf_service = PdfGeneratorService.new(
            document,
            controller: @controller,
            organization: @organization
          )
          
          pdf_service.generate_pdf
        end
        
        def safe_filename_for_document(document, index)
          base_name = document.document_name.presence || "Document_#{document.id}"
          
          # Sanitize filename for ZIP entry
          sanitized_name = base_name
            .gsub(/[^\w\s\-._()]/i, '') # Remove special characters except basic ones
            .gsub(/\s+/, '_')           # Replace spaces with underscores
            .strip
          
          # Ensure filename is not empty
          sanitized_name = "Document_#{index + 1}" if sanitized_name.blank?
          
          # Add recipient info if available
          if document.application&.user&.additional_data
            additional_data = document.application.user.additional_data
            if additional_data.first_name.present? && additional_data.last_name.present?
              user_name = "#{additional_data.first_name}_#{additional_data.last_name}"
              user_name = user_name.gsub(/[^\w\s\-._()]/i, '').gsub(/\s+/, '_')
              sanitized_name = "#{user_name}_#{sanitized_name}"
            end
          end
          
          # Ensure unique filename within ZIP
          "#{sanitized_name}.pdf"
        end
        
        def zip_filename
          timestamp = Time.current.strftime("%Y%m%d_%H%M%S")
          base_name = "dokumenty_#{timestamp}"
          
          # Add offer info if available
          if @documents.first&.offer
            offer_title = @documents.first.offer.title&.values&.first || "oferta"
            offer_slug = offer_title.parameterize.presence || "oferta"
            base_name = "#{offer_slug}_#{timestamp}"
          end
          
          "#{base_name}.zip"
        end
        
        def increment_downloads_counters
          @documents.each do |document|
            begin
              document.increment_downloads!
            rescue StandardError => e
              Rails.logger.error "Failed to increment downloads counter for document #{document.id}: #{e.message}"
              # Continue with other documents
            end
          end
        end
      end
    end
  end
end
