# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Command that bulk destroys multiple generated documents
        class BulkDestroyGeneratedDocuments < Decidim::Command
          def initialize(document_ids, documents_scope, current_user)
            @document_ids = document_ids
            @documents_scope = documents_scope
            @current_user = current_user
          end

          def call
            return broadcast(:invalid) unless @document_ids.present?

            transaction do
              destroyed_count = destroy_documents!
              log_actions
              
              if destroyed_count > 0
                broadcast(:ok, destroyed_count)
              else
                broadcast(:invalid)
              end
            end
          end

          private

          attr_reader :document_ids, :documents_scope, :current_user

          def destroy_documents!
            destroyed_count = 0
            
            @document_ids.each do |doc_id|
              document = @documents_scope.find_by(id: doc_id)
              if document
                document.soft_delete!
                destroyed_count += 1
                @destroyed_documents ||= []
                @destroyed_documents << document
              end
            end
            
            destroyed_count
          end

          def log_actions
            @destroyed_documents&.each do |document|
              Decidim.traceability.perform_action!(
                :delete,
                document,
                @current_user
              )
            end
          end
        end
      end
    end
  end
end
