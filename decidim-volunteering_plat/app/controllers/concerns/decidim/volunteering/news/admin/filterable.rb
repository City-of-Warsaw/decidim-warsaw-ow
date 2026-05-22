# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        module Filterable
          extend ActiveSupport::Concern

          included do
            include Decidim::Volunteering::Admin::Filterable

            helper_method :authors, :statuses

            def base_query
              collection
            end

            def authors
              @authors ||= Decidim::User.joins(:news)
                                        .includes(:additional_data)
                                        .references(:additional_data)
                                        .order("additional_data.last_name asc, additional_data.first_name asc")
                                        .distinct
                                        .filter_map do |user|
                next unless user.additional_data

                ["#{user.additional_data.first_name} #{user.additional_data.last_name}", user.id]
              end
            end

            def statuses
              [
                [t("status.published", scope: "decidim.admin.news"), false],
                [t("status.unpublished", scope: "decidim.admin.news"), true]
              ]
            end

            def filters
              [:decidim_author_id_eq, :title_eq, :published_at_null]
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
