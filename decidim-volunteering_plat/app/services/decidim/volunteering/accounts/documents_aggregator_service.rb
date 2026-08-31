# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      # Service to aggregate all document types for user documents view
      class DocumentsAggregatorService
        def initialize(application, current_user)
          @application = application
          @current_user = current_user
          @offer = application.offer
        end

        def call(search_term: nil)
          documents = collect_all_documents
          documents = filter_by_search(documents, search_term) if search_term.present?
          sort_documents(documents)
        end

        private

        attr_reader :application, :current_user, :offer

        def collect_all_documents
          documents = []

          # Add work card if exists and is visible (final and not withdrawn)
          # or show withdrawal notice if there is a withdrawn card
          work_card = Decidim::Volunteering::WorkCard
                      .where(application: @application, offer: offer)
                      .visible_to_volunteers
                      .order(version: :desc)
                      .first

          if work_card.present?
            documents << DocumentWrapper.new(work_card, :work_card)
          elsif Decidim::Volunteering::WorkCard.has_withdrawn_card?(@application, offer.id)
            # Show withdrawal notice when card is being updated
            documents << DocumentWrapper.new(nil, :work_card_withdrawn)
          end

          # Add offer files
          offer_files = filtered_offer_files
          offer_files.each do |file|
            documents << DocumentWrapper.new(file, :offer_file)
          end

          # Add generated documents
          generated_documents = filtered_generated_documents
          generated_documents.each do |document|
            documents << DocumentWrapper.new(document, :generated_document)
          end

          documents
        end

        def filtered_offer_files
          Decidim::Volunteering::Offers::OfferFile
            .where(offer: offer)
            .select do |file|
              Volunteering::Offers::OfferRepositoryAccessQuery.accessible_for?(
                application: @application,
                share_config: file.inherited_share
              )
            end
        end

        def filtered_generated_documents
          Decidim::Volunteering::DocumentGenerator::GeneratedDocument
            .where(application: application)
            .visible_to_volunteers
            .not_deleted
            .valid
            .joins(:template)
        end

        def filter_by_search(documents, search_term)
          sanitized_term = search_term.strip.downcase

          documents.select do |document|
            document.searchable_text.downcase.include?(sanitized_term)
          end
        end

        def sort_documents(documents)
          documents.sort_by(&:created_at).reverse
        end
      end
    end
  end
end
