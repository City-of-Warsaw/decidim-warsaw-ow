# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class RemoveNews < Decidim::Command

          def initialize(news, current_user)
            @news = news
            @current_user = current_user
          end

          def call
            PaperTrail.request(enabled: false) do
              destroy_news
            end

            broadcast(:ok, @news)
          end

          private

          def destroy_news
            Decidim.traceability.perform_action!(
              :delete,
              @news,
              current_user
            ) do
              @news.versions.destroy_all
              @news.destroy!
            end
          end
        end
      end
    end
  end
end
