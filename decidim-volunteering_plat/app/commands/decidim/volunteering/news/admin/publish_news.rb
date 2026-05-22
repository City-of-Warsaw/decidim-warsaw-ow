# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class PublishNews < Decidim::Command

          def initialize(news, user)
            @news = news
            @user = user
          end

          def call
            broadcast(:invalid) if @news.published?

            Decidim.traceability.perform_action!(:publish, @news, @user) do
              @news.publish!
            end

            broadcast(:ok)
          end
        end
      end
    end
  end
end
