# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class NewsTrashCleanUpJob < ApplicationJob
          queue_as :default

          def perform
            news_list = Decidim::Volunteering::News::News.deleted.where("deleted_at < ?", Decidim::Volunteering::News.news_max_days_in_trash.ago)
            news_list.destroy_all
          end
        end
      end
    end
  end
end
