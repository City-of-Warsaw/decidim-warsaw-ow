# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # A form object used to export individual applications
        class ExportIndividualApplicationsForm < Decidim::Form
          attribute :export_type, String
          attribute :format, String
          attribute :selected_ids, Array
          attribute :filtered_collection

          validates :export_type, inclusion: { in: %w[all filtered selected] }
          validates :format, inclusion: { in: %w[csv xls pdf] }
          validates :selected_ids, presence: true, if: :selected_export?

          def selected_ids
            return [] unless super.present?
            
            # Handle both array and comma-separated string
            if super.is_a?(Array)
              super.compact_blank.map(&:to_i)
            else
              super.to_s.split(',').compact_blank.map(&:to_i)
            end
          end

          private

          def selected_export?
            export_type == 'selected'
          end
        end
      end
    end
  end
end
