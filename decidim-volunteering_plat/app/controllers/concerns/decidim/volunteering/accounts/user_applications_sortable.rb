# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      module UserApplicationsSortable
        extend ActiveSupport::Concern
        included do

          include Decidim::VolunteeringPlat::Sortable

          def default_sort_option
            :joined_at_desc
          end

          def sort_options
            [:joined_at_asc, :joined_at_desc, :title_asc, :title_desc]
          end

          def order(user_applications)
            case sort_name
            when :title
              user_applications.sort_by_title(sort_dir || :asc)
            else
              user_applications.sort_by_publish_date(sort_dir || :desc)
            end
          end
        end
      end
    end
  end
end
