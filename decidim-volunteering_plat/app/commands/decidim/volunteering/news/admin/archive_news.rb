# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class ArchiveNews < Decidim::Command

          def initialize(news, user)
            @news = news
            @user = user
          end

          def call
            return broadcast(:invalid) if @news.status_archived?

            update_news

            broadcast(:ok, @news)
          end

          private

          def update_news
            Decidim.traceability.perform_action!(:archive, @news, @user) do
              transaction do
                @news.status = :archived
                @news.save!
              end
            end
          end
        end
      end
    end
  end
end
