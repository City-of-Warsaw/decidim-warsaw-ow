# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class RemoveNewsCollection < Decidim::Command

          def initialize(news_collection, current_user)
            @news_collection = news_collection
            @current_user = current_user
          end

          def call
            return broadcast(:invalid) if @news_collection.empty?

            PaperTrail.request(enabled: false) do
              destroy_news_collection
            end

            broadcast(:ok, @news_collection)
          end

          private

          def destroy_news_collection
            @news_collection.each do |news|
              Decidim.traceability.perform_action!(
                :delete,
                news,
                current_user
              ) do
                news.versions.destroy_all
                news.destroy!
              end
            end
          end
        end
      end
    end
  end
end
