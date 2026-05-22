# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        class GeneratedDocumentsController < Decidim::Admin::ApplicationController
          include Decidim::Admin::Filterable
          include Decidim::Paginable
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::Volunteering::Offers::Admin::OfferBreadcrumbs

          # Command aliases for better readability
          ToggleDocumentVisibility = Decidim::Volunteering::DocumentGenerator::Admin::ToggleDocumentVisibility
          BulkDestroyGeneratedDocuments = Decidim::Volunteering::DocumentGenerator::Admin::BulkDestroyGeneratedDocuments

          register_permissions(::Decidim::Volunteering::DocumentGenerator::Admin::GeneratedDocumentsController,
                               ::Decidim::Volunteering::DocumentGenerator::Permissions,
                               ::Decidim::Admin::Permissions)

          helper Decidim::Volunteering::DocumentGenerator::Admin::ApplicationHelper

          layout "decidim/admin/offers/offer"

          helper_method :generated_documents, :generated_document

          before_action :set_breadcrumbs

          def index
            enforce_permission_to(:read, :generated_documents, offer:)
            @generated_documents = paginate(filtered_collection)
          end

          def show
            enforce_permission_to(:read, :generated_documents, offer:)
          end

          def edit
            enforce_permission_to(:update, :generated_documents, offer:)
            @form = form(Decidim::Volunteering::DocumentGenerator::Admin::GeneratedDocumentForm).from_model(generated_document)
          end

          def update
            enforce_permission_to(:update, :generated_documents, offer:)
            @form = form(Decidim::Volunteering::DocumentGenerator::Admin::GeneratedDocumentForm).from_params(params)

            Decidim::Volunteering::DocumentGenerator::Admin::UpdateGeneratedDocument.call(@form, generated_document) do
              on(:ok) do
                flash[:notice] = I18n.t("generated_documents.update.success", scope: "decidim.admin.document_generator")
                redirect_to generated_documents_templates_path
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("generated_documents.update.error", scope: "decidim.admin.document_generator")
                render :edit
              end
            end
          end

          def toggle_visibility
            enforce_permission_to(:update, :generated_documents, offer:)
            
            ToggleDocumentVisibility.call(generated_document, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("generated_documents.toggle_visibility.success", scope: "decidim.admin.document_generator")
              end
              
              on(:invalid) do
                flash[:alert] = I18n.t("generated_documents.toggle_visibility.error", scope: "decidim.admin.document_generator")
              end
            end
            
            redirect_to generated_documents_templates_path
          end

          def download
            enforce_permission_to(:read, :generated_documents, offer:)
            
            pdf_service = Decidim::Volunteering::DocumentGenerator::PdfGeneratorService.new(
              generated_document,
              controller: self,
              organization: current_organization
            )
            
            unless pdf_service.send_pdf_download
              flash[:alert] = I18n.t("generated_documents.show.no_file", scope: "decidim.admin.document_generator")
              redirect_to generated_documents_templates_path
            end
          end

          def bulk_destroy
            enforce_permission_to(:delete, :generated_documents, offer:)
            
            document_ids = params[:document_ids] || []
            
            BulkDestroyGeneratedDocuments.call(document_ids, generated_documents, current_user) do
              on(:ok) do |destroyed_count|
                flash[:notice] = I18n.t("generated_documents.bulk_destroy.success", 
                                      scope: "decidim.admin.document_generator", 
                                      count: destroyed_count)
              end
              
              on(:invalid) do
                flash[:alert] = I18n.t("generated_documents.bulk_destroy.error", scope: "decidim.admin.document_generator")
              end
            end

            redirect_to generated_documents_templates_path
          end

          def bulk_download
            enforce_permission_to(:read, :generated_documents, offer:)
            
            document_ids = params[:document_ids] || []
            documents = generated_documents.where(id: document_ids)
            
            if documents.empty?
              flash[:alert] = I18n.t("generated_documents.bulk_download.no_files", scope: "decidim.admin.document_generator")
              redirect_to generated_documents_templates_path
              return
            end

            # Use ZIP service for multiple documents
            if documents.count == 1
              # For single document, use direct PDF download
              document = documents.first
              
              pdf_service = Decidim::Volunteering::DocumentGenerator::PdfGeneratorService.new(
                document,
                controller: self,
                organization: current_organization
              )
              
              unless pdf_service.send_pdf_download
                flash[:alert] = I18n.t("generated_documents.bulk_download.no_files", scope: "decidim.admin.document_generator")
                redirect_to generated_documents_templates_path
              end
            else
              # For multiple documents, use ZIP service
              zip_service = Decidim::Volunteering::DocumentGenerator::BulkPdfZipService.new(
                documents,
                controller: self,
                organization: current_organization
              )
              
              unless zip_service.send_zip_download
                flash[:alert] = I18n.t("generated_documents.bulk_download.error", scope: "decidim.admin.document_generator")
                redirect_to generated_documents_templates_path
              end
            end
          end

          def destroy
            enforce_permission_to(:delete, :generated_documents, offer:)
            
            DestroyGeneratedDocument.call(generated_document, current_user) do
              on(:ok) do
                flash[:notice] = I18n.t("generated_documents.destroy.success", scope: "decidim.admin.document_generator")
              end
              on(:error) do
                flash[:alert] = I18n.t("generated_documents.destroy.error", scope: "decidim.admin.document_generator")
              end
            end

            redirect_to generated_documents_templates_path
          end

          private

          def filtered_collection
            @filtered_collection ||= GeneratedDocumentsQuery.new(
              current_organization,
              current_user,
              offer,
              filter_params
            ).query
          end

          def filter_params
            if params[:filter].present?
              params.require(:filter).permit(:status, :template_type, :from_date, :to_date, :author_id, :template_id, :volunteer_name, :sort_by, :sort_direction)
            else
              {}
            end
          end

          def generated_documents
            @generated_documents ||= filtered_collection
          end

          def generated_document
            @generated_document ||= generated_documents.find(params[:id])
          end

          def set_breadcrumbs
            return unless params[:id].present?

            controller_breadcrumb_items << {
              label: translated_attribute(generated_document.custom_name),
              active: true
            }
          end
        end
      end
    end
  end
end
