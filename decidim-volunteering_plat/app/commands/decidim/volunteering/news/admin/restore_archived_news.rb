# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class RestoreArchivedNews < Decidim::Command

          def initialize(news, user)
            @news = news
            @user = user
          end

          def call
            restore_news
            broadcast(:ok, @news)
          end

          private

          def restore_news
            Decidim.traceability.perform_action!(:restore_archived, @news, @user) do
              transaction do
                @news.status = :active
                @news.save!
              end
            end
          end
        end
      end
    end
  end
end
