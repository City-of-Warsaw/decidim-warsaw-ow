# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module ContentBlocks
        class LatestNewsCell < Decidim::ViewModel

          def initialize(*)
            super
            @unique_id = SecureRandom.hex(6)
          end

          def news_list
            @news_list ||= Decidim::Volunteering::News::OrganizationNews.new(current_organization).homepage
          end

          def component_id
            "latest-news-#{@unique_id}"
          end
        end
      end
    end
  end
end
