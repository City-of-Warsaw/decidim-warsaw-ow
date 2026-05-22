# frozen_string_literal: true

module Decidim
  module Repository
    module Admin
      module Filterable
        extend ActiveSupport::Concern

        included do
          include Decidim::Volunteering::Admin::Filterable

          def base_query
            query = collection
            
            # Add JOIN for content_type filtering if needed
            if params[:q]&.dig(:content_type_eq).present? || params[:q]&.dig(:content_type_cont).present? || params[:q]&.dig(:content_type_matches).present?
              query = query.with_attachment
            end
            
            query
          end

          def query
            @query ||= base_query.ransack(
              params[:q],
              auth_object: :admin
            )
          end

          def search_field_predicate
            :title_or_description_cont
          end

          def filters
            [
              :title_or_description_cont,
              :content_type_eq,
              :content_type_cont,
              :content_type_matches
            ]
          end

          def content_type_options
            # Get unique content types from existing files
            content_types = Decidim::Repository::File.joins(:file_attachment)
                                                    .joins("INNER JOIN active_storage_blobs ON active_storage_blobs.id = active_storage_attachments.blob_id")
                                                    .distinct
                                                    .pluck("active_storage_blobs.content_type")
                                                    .compact
                                                    .sort
            
            content_types.map { |type| [type, type] }
          end

          def filtered_collection
            result = query.result
            
            # Handle content type filtering manually if ransacker isn't working
            if params[:q]&.dig(:content_type_eq).present?
              content_type = params[:q][:content_type_eq]
              result = result.where("active_storage_blobs.content_type = ?", content_type)
            end
            
            # Debug: Let's see what's happening
            Rails.logger.debug "Ransack params: #{params[:q]}"
            Rails.logger.debug "Generated SQL: #{result.to_sql}"
            
            result
          end
        end
      end
    end
  end
end
