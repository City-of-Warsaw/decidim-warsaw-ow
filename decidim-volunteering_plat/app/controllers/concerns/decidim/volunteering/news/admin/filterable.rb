# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        module Filterable
          extend ActiveSupport::Concern

          included do
            include Decidim::Volunteering::Admin::Filterable

            helper_method :authors, :statuses, :highlighted_options

            def base_query
              collection
            end

            def authors
              @authors ||= begin
                users = Decidim::User.joins(:news).includes(:additional_data).distinct.to_a
                Decidim::Volunteering::Accounts::ProfileNameOrder.sort_records(
                  users,
                  last_name: ->(user) { user.additional_data&.last_name },
                  first_name: ->(user) { user.additional_data&.first_name }
                ).filter_map do |user|
                  next unless user.additional_data

                  ["#{user.additional_data.first_name} #{user.additional_data.last_name}", user.id]
                end
              end
            end

            def statuses
              [
                [t("status.published", scope: "decidim.admin.news"), false],
                [t("status.unpublished", scope: "decidim.admin.news"), true]
              ]
            end

            def highlighted_options
              [
                [t("highlighted_yes", scope: "decidim.volunteering.news.admin.news.filters"), false],
                [t("highlighted_no", scope: "decidim.volunteering.news.admin.news.filters"), true]
              ]
            end

            def filters
              [:decidim_author_id_eq, :title_eq, :published_at_null, :highlight_position_null]
            end

            def collection
              @collection ||= Decidim::Volunteering::News::Admin::OrganizationNews.new(current_organization).query
            end
          end
        end
      end
    end
  end
end
