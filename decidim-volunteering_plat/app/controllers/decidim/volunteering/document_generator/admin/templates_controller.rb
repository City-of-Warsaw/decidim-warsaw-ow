# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        class TemplatesController < Decidim::Admin::ApplicationController
          include Decidim::Volunteering::DocumentGenerator::Admin::Templates::Filterable
          include Decidim::Paginable
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::Volunteering::Offers::Admin::OfferBreadcrumbs

          register_permissions(::Decidim::Volunteering::DocumentGenerator::Admin::TemplatesController,
                               ::Decidim::Volunteering::DocumentGenerator::Permissions,
                               ::Decidim::Admin::Permissions)

          helper Decidim::Volunteering::DocumentGenerator::Admin::ApplicationHelper

          layout "decidim/admin/offers/offer"

          helper_method :filter_params, :template, :template_editable?, :template_deletable?, :generated_documents_collection

          def index
            enforce_permission_to(:read, :document_generator, offer:)
            @collection = document_templates_collection
            @templates = filtered_collection
          end

          def show
            enforce_permission_to(:read, :document_generator, offer:)
          end

          def new
            enforce_permission_to(:create, :document_generator, offer:)
            @form = form(Decidim::Volunteering::DocumentGenerator::Admin::DocumentTemplateForm).instance
            
            # Pre-fill offer_id if coming from offer context
            if offer.present?
              @form.decidim_volunteering_offer_id = offer.id
            elsif params.dig(:q, :offer_id).present?
              @form.decidim_volunteering_offer_id = params[:q][:offer_id].to_i
            end
          end

          def create
            enforce_permission_to(:create, :document_generator, offer:)
            @form = form(Decidim::Volunteering::DocumentGenerator::Admin::DocumentTemplateForm).from_params(params)

            ## check if user is organizer. If so, set template_type="institution"
            @form.template_type = "institution" if current_user.organizer? && @form.template_type.blank?
            
            # Auto-fill offer_id if coming from offer context
            if offer.present? && @form.decidim_volunteering_offer_id.blank?
              @form.decidim_volunteering_offer_id = offer.id
            end

            CreateDocumentTemplate.call(@form) do
              on(:ok) do |new_template|
                flash[:notice] = I18n.t("templates.create.success", scope: "decidim.admin.document_generator")
                redirect_to templates_path
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("templates.create.error", scope: "decidim.admin.document_generator")
                
                # Check if this is a duplication attempt
                if params[:duplicate_from].present?
                  render :duplicate
                else
                  render :new
                end
              end
            end
          end

          def edit
            enforce_permission_to(:update, :document_generator, offer:)
            @form = form(Decidim::Volunteering::DocumentGenerator::Admin::DocumentTemplateForm).from_model(template)
          end

          def update
            enforce_permission_to(:update, :document_generator, offer:)
            @form = form(Decidim::Volunteering::DocumentGenerator::Admin::DocumentTemplateForm).from_params(params)

            UpdateDocumentTemplate.call(@form, template) do
              on(:ok) do |new_template|
                flash[:notice] = I18n.t("templates.update.success", scope: "decidim.admin.document_generator")
                redirect_to templates_path
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("templates.update.error", scope: "decidim.admin.document_generator")
                render :edit
              end
            end
          end

          def destroy
            enforce_permission_to(:delete, :document_generator, offer:)
            
            DestroyDocumentTemplate.call(template, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("templates.destroy.success", scope: "decidim.admin.document_generator")
              end
              on(:error) do
                flash[:alert] = I18n.t("templates.destroy.error", scope: "decidim.admin.document_generator")
              end
            end

            redirect_to templates_path
          end

          def preview
            enforce_permission_to(:read, :document_generator, offer:)
            render "decidim/shared/admin/document_templates/preview"
          end

          def preview_pdf
            if params[:id].present?
              # Existing template preview
              enforce_permission_to(:read, :document_generator, offer:)
              
              sample_document = generate_sample_document_from_template(template)
              
              pdf_service = Decidim::Volunteering::DocumentGenerator::PdfGeneratorService.new(
                sample_document,
                controller: self,
                organization: current_organization
              )
              
              unless pdf_service.send_pdf_download
                flash[:alert] = I18n.t("templates.preview_pdf.error", scope: "decidim.admin.document_generator")
                redirect_to templates_path
              end
            else
              # New template preview from form
              enforce_permission_to(:create, :document_generator, offer:)
              generate_preview_pdf_from_params
            end
          end

          def duplicate
            enforce_permission_to(:create, :document_generator, offer:)
            
            @form = form(DocumentTemplateForm).from_model(template)
            
            # Modify name to show it's a copy
            base_name = @form.name.is_a?(Hash) ? @form.name : { I18n.locale => @form.name.to_s }
            @form.name = base_name.transform_values do |name|
              "#{name} (#{I18n.t('copy', scope: 'decidim.admin.document_generator.templates')})"
            end
            
            render :duplicate
          end

          def generated_documents
            @collection = generated_documents_collection
            @generated_documents = filtered_collection
            render :generated_documents
          end

          private

          def base_query
            @collection
          end

          def document_templates_collection
            @document_templates_collection ||= DocumentTemplatesQuery.new(
              current_organization,
              current_user,
              offer,
              filter_params
            ).query
          end

          def filter_params
            if params[:q].present?
              params.require(:q).permit(:template_type, :scope, :offer_id, :volunteer_name, :sort_by, :sort_direction, :status, :template_id)
            else
              {}
            end
          end

          def generated_documents_collection
            @generated_documents_collection ||= Decidim::Volunteering::DocumentGenerator::Admin::GeneratedDocumentsQuery.new(
              current_organization,
              current_user,
              offer,
              filter_params
            ).query
          end

          def template
            @template ||= if params[:duplicate_from].present?
              # Allow duplicating from any template in the organization
              Decidim::Volunteering::DocumentGenerator::DocumentTemplate
                .where(organization: current_organization)
                .find(params[:duplicate_from])
            else
              document_templates_collection.find(params[:id])
            end
          end

          def template_editable?(template)
            template.editable?(current_user)
          end

          def template_deletable?(template)
            template.deletable?(current_user)
          end

          def generate_sample_document_from_template(template)
            # Create a mock GeneratedDocument with sample data for preview
            sample_document = Decidim::Volunteering::DocumentGenerator::GeneratedDocument.new(
              template: template,
              organization: template.organization,
              generated_by: current_user,
              offer: template.offer
            )
            
            # Generate sample content with placeholder data
            sample_content = format_content_for_pdf(template.content)
            sample_data = generate_sample_placeholder_data
            
            sample_data.each do |placeholder, value|
              sample_content = sample_content.gsub(placeholder, value)
            end
            
            # Set the processed content
            sample_document.define_singleton_method(:generate_content) { sample_content }
            sample_document.define_singleton_method(:document_name) { "#{translated_attribute(template.name)}_przykład" }
            
            sample_document
          end

          def generate_sample_placeholder_data
            {
              "[Imię_i_nazwisko]" => "Jan Kowalski",
              "[PESEL]" => "85010112345",
              "[Adres_zamieszkania]" => "ul. Główna 15/3, 00-001 Warszawa",
              "[Data_urodzenia]" => "1 stycznia 1985",
              "[Numer_telefonu]" => "+48 123 456 789",
              "[Adres_email]" => "jan.kowalski@example.com",
              "[Stanowiska]" => "Wolontariusz ds. komunikacji, Asystent organizacyjny",
              "[Liczba_godzin]" => "40h 30min",
              "[Daty_zaangażowania]" => "01.03.2024 - 31.12.2024"
            }
          end

          def generate_preview_pdf_from_params
            content = params[:preview_content]
            name = params[:preview_name] || "Podgląd szablonu"
            
            unless content.present?
              flash[:alert] = I18n.t("templates.preview_pdf.no_content", scope: "decidim.admin.document_generator")
              redirect_to templates_path
              return
            end
            
            # Format content for PDF rendering
            processed_content = format_content_for_pdf(content)
            
            # Replace placeholders with sample data
            sample_data = generate_sample_placeholder_data
            
            sample_data.each do |placeholder, value|
              processed_content = processed_content.gsub(placeholder, value)
            end
            
            # Create a temporary document-like object
            sample_document = Decidim::Volunteering::DocumentGenerator::GeneratedDocument.new(
              organization: current_organization,
              generated_by: current_user,
              offer: offer
            )
            
            sample_document.define_singleton_method(:generate_content) { processed_content }
            sample_document.define_singleton_method(:document_name) { "#{name}_przykład" }
            
            pdf_service = Decidim::Volunteering::DocumentGenerator::PdfGeneratorService.new(
              sample_document,
              controller: self,
              organization: current_organization
            )
            
            unless pdf_service.send_pdf_download
              flash[:alert] = I18n.t("templates.preview_pdf.error", scope: "decidim.admin.document_generator")
              redirect_to templates_path
            end
          end

          def format_content_for_pdf(content)
            return content unless content.present?
            
            # Convert different types of line breaks to proper HTML
            formatted_content = content.dup
            
            # Handle plain text line breaks (when content is not in HTML paragraphs)
            unless formatted_content.include?('<p>') || formatted_content.include?('<br')
              # Convert \n to <br> for plain text
              formatted_content = formatted_content.gsub(/\r?\n/, '<br>')
            else
              # For HTML content, ensure proper paragraph and line break handling
              # Convert \n within paragraphs to <br>
              formatted_content = formatted_content.gsub(/(?<!<\/p>)\n(?!<p>)/, '<br>')
              
              # Handle existing <br> tags - ensure each one creates a new line in PDF
              # Convert self-closing <br/> and <br /> to <br>
              formatted_content = formatted_content.gsub(/<br\s*\/?>/, '<br>')
              
              # Ensure multiple <br> tags each create separate lines (don't clean them up)
              # Each <br> should result in a line break in the PDF
              
              # Ensure empty paragraphs are rendered with proper spacing
              formatted_content = formatted_content.gsub(/<p><br><\/p>/, '<p>&nbsp;</p>')
              formatted_content = formatted_content.gsub(/<p>\s*<\/p>/, '<p>&nbsp;</p>')
            end
            
            # DON'T clean up multiple consecutive <br> tags - each should create a new line
            # formatted_content = formatted_content.gsub(/(<br\s*\/?>){3,}/, '<br><br>')
            
            formatted_content
          end
        end
      end
    end
  end
end
