# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      class DocumentsController < ApplicationController
        include Decidim::Admin::Filterable
        helper Decidim::Volunteering::Accounts::SidebarHelper
        include Decidim::Paginable

        helper_method :application

        def index
          enforce_permission_to(:enter, :documents, application:)
          @application ||= application
          @offer ||= application.offer

          # Use the new aggregator service to get all documents
          aggregator = Decidim::Volunteering::Accounts::DocumentsAggregatorService.new(@application, current_user)
          @documents = aggregator.call(search_term: search_params)

          # Paginate the unified documents collection
          @documents = Kaminari.paginate_array(@documents).page(params[:page]).per(10)
        end

        def download
          enforce_permission_to(:download, :documents, application:)

          # Find the generated document specifically
          document = Decidim::Volunteering::DocumentGenerator::GeneratedDocument
                     .where(application:)
                     .visible_to_volunteers
                     .not_deleted
                     .valid
                     .find(params[:id])

          if document.can_be_downloaded_by?(current_user)
            pdf_service = Decidim::Volunteering::DocumentGenerator::PdfGeneratorService.new(
              document,
              controller: self,
              organization: current_organization
            )

            unless pdf_service.send_pdf_download
              flash[:alert] = t("document_content_error", scope: "decidim.volunteering.offers.user_applications")
              redirect_to individual_documents_path(application_id: application.id)
            end
          else
            flash[:alert] = t("download_error", scope: "decidim.volunteering.offers.user_applications")
            redirect_to individual_documents_path(application_id: application.id)
          end
        end

        def download_file
          enforce_permission_to(:download, :documents, application:)

          file = Offers::OfferFile
                     .where(offer: application.offer)
                     .find(params[:id])

          file_download_service = Offers::OfferFileDownloadService.new(application, file, controller: self)

          if file_download_service.can_download?
            file_download_service.download
          else
            flash[:alert] = t("download_error", scope: "decidim.volunteering.offers.user_applications")
            redirect_to individual_documents_path(application_id: application.id)
          end
        end

        def download_work_card
          enforce_permission_to(:download, :documents, application:)

          # Find the work card for current user and offer (only final and not withdrawn)
          work_card = Decidim::Volunteering::WorkCard
                      .visible_to_volunteers
                      .find_by(
                        user: current_user,
                        offer: application.offer
                      )

          unless work_card
            flash[:alert] = t("work_card_not_found", scope: "decidim.volunteering.offers.user_applications")
            redirect_to individual_documents_path(application_id: application.id)
            return
          end

          # Check if work card has entries
          unless work_card.work_card_entries.any?
            flash[:alert] = t("work_card_not_ready", scope: "decidim.volunteering.offers.user_applications")
            redirect_to individual_documents_path(application_id: application.id)
            return
          end

          pdf_service = Decidim::Volunteering::WorkCards::WorkCardPdfService.new(
            work_card,
            controller: self,
            organization: current_organization
          )

          unless pdf_service.send_pdf_download
            flash[:alert] = t("work_card_pdf_error", scope: "decidim.volunteering.offers.user_applications")
            redirect_to individual_documents_path(application_id: application.id)
          end
        end

        private

        def generated_documents
          @generated_documents ||= Decidim::Volunteering::DocumentGenerator::GeneratedDocument
                                   .where(application:)
                                   .visible_to_volunteers
                                   .not_deleted
                                   .valid
                                   .joins(:template)
        end

        def search_params
          params[:search]&.strip
        end

        def application
          @application ||= Decidim::Volunteering::Offers::OfferApplication.find(params[:application_id])
        end
      end
    end
  end
end
