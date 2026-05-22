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
                      .where(user: current_user, offer: offer)
                      .visible_to_volunteers
                      .order(version: :desc)
                      .first
          
          if work_card.present?
            documents << DocumentWrapper.new(work_card, :work_card)
          elsif Decidim::Volunteering::WorkCard.has_withdrawn_card?(current_user.id, offer.id)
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
          task_teams_ids = Decidim::Volunteering::Offers::OfferTaskTeamMember
                            .where(user: current_user, decidim_volunteering_offer_task_team_id: offer.task_teams)
                            .pluck(:decidim_volunteering_offer_task_team_id)
                            .map(&:to_s)
          
          positions_ids = Decidim::Volunteering::Offers::OfferApplicationPosition
                           .where(decidim_volunteering_offer_application_id: application.id)
                           .pluck(:decidim_volunteering_offer_position_id)
                           .map(&:to_s)

          all_files = Decidim::Volunteering::Offers::OfferFile.where(offer: offer)
          
          filtered_files = all_files.select do |file|
            # Skip files that are explicitly not shared
            next false if file.inherited_share["share"] == "none"
            
            share_all = file.inherited_share["share"] == "all"
            
            # For task teams sharing, check if user is in any of the specified teams
            share_task_teams = file.inherited_share["share"] == "task_team_share" &&
                              file.inherited_share["task_team_ids"].present? &&
                              (task_teams_ids & file.inherited_share["task_team_ids"].reject(&:blank?)).any?
            
            # For positions sharing, check if user has any of the specified positions
            share_positions = file.inherited_share["share"] == "position_share" &&
                             file.inherited_share["position_ids"].present? &&
                             (positions_ids & file.inherited_share["position_ids"].reject(&:blank?)).any?
            
            share_all || share_task_teams || share_positions
          end
          
          filtered_files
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
