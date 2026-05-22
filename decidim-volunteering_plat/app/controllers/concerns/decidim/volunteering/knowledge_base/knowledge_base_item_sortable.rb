# frozen_string_literal: true

module Decidim
  module Volunteering
    module KnowledgeBase
      module KnowledgeBaseItemSortable
        extend ActiveSupport::Concern
        included do

          include Decidim::VolunteeringPlat::Sortable

          def default_sort_option
            :created_at_desc
          end

          def sort_options
            [:published_at_asc, :published_at_desc, :title_asc, :title_desc]
          end

          def order(knowledge_base_items)
            case sort_name
            when :title
              knowledge_base_items.sort_by_title(sort_dir || :asc)
            else
              knowledge_base_items.sort_by_publish_date(sort_dir || :desc)
            end
          end
        end
      end
    end
  end
end
