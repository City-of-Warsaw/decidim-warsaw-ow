# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class NewsHighlightCleanupJob < ApplicationJob
          queue_as :default

          def perform
            Decidim::Volunteering::News::News
              .where.not(highlight_position: nil)
              .where("visibility_end_date < ?", Time.current)
              .update_all(highlight_position: nil, updated_at: Time.current)
          end
        end
      end
    end
  end
end
