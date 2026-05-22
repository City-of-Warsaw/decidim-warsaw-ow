# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module AdminLog
        class NewsPresenter < Decidim::Log::BasePresenter

          private

          def action_string
            case action
            when "archive", "create", "delete", "publish", "restore", "restore_archived", "restore_version", "soft_delete", "unpublish", "update"
              "decidim.volunteering.news.admin_log.news.#{action}"
            else
              super
            end
          end

          def diff_fields_mapping
            {
              title: :i18n,
              description: :i18n,
              slug: :string,
              lead: :i18n,
              visibility_start_date: :datetime,
              visibility_end_date: :datetime,
              meta_title: :i18n,
              meta_description: :i18n,
            }
          end
        end
      end
    end
  end
end
