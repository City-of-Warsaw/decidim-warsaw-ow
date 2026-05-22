# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      # Service for generating PDF documents from templates
      class PdfGeneratorService
        include ActionView::Helpers
        include Decidim::Volunteering::DocumentGenerator::DocumentHelper
        
        def initialize(document, context = {})
          @document = document
          @context = context
          @controller = context[:controller]
        end
        
        # Generate PDF from document content
        def generate_pdf
          content = @document.generate_content
          return nil unless content.present?
          
          # Prepare HTML content for PDF
          html_content = prepare_html_content(content)
          
          # Generate PDF using WickedPdf
          pdf_options = pdf_generation_options
          
          begin
            WickedPdf.new.pdf_from_string(html_content, pdf_options)
          rescue StandardError => e
            Rails.logger.error "PDF generation failed: #{e.message}"
            Rails.logger.error "WickedPdf config: #{WickedPdf.config.inspect}"
            
            # Check if wkhtmltopdf executable exists and is working
            exe_path = WickedPdf.config[:exe_path]
            if exe_path && File.exist?(exe_path)
              Rails.logger.error "wkhtmltopdf executable exists at #{exe_path} but failed to run"
              # Try to run version command to see what's wrong
              begin
                version_output = `#{exe_path} --version 2>&1`
                Rails.logger.error "wkhtmltopdf version check output: #{version_output}"
              rescue StandardError => version_error
                Rails.logger.error "wkhtmltopdf version check failed: #{version_error.message}"
              end
            else
              Rails.logger.error "wkhtmltopdf executable not found at #{exe_path}"
            end
            
            raise e
          end
        end
        
        # Generate and send PDF as download
        def send_pdf_download
          pdf_data = generate_pdf
          return false unless pdf_data
          
          # Try to increment downloads counter
          begin
            @document.increment_downloads!
          rescue StandardError => e
            # Log error but don't fail the download
            Rails.logger.error "Failed to increment downloads counter: #{e.message}"
          end
          
          @controller.send_data(
            pdf_data,
            filename: pdf_filename,
            type: 'application/pdf',
            disposition: 'attachment'
          )
          
          true
        end
        
        private
        
        def prepare_html_content(content)
          return content unless @controller
          
          @controller.render_to_string(
            inline: content,
            layout: 'pdf',
            locals: {
              document: @document,
              template: @document.template,
              organization: @context[:organization] || @document.organization
            }
          )
        end
        
        def pdf_generation_options
          {
            page_size: 'A4',
            encoding: 'UTF-8',
            margin: {
              top: '0.75in',
              bottom: '0.75in',
              left: '0.75in',
              right: '0.75in'
            },
            print_media_type: true,
            disable_smart_shrinking: true,
            enable_local_file_access: true,
            lowquality: false,
            dpi: 300
          }
        end
        
        def pdf_filename
          "#{@document.document_name.parameterize}.pdf"
        end
      end
    end
  end
end
