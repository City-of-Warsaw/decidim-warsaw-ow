# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class UnpublishNews < Decidim::Command

          def initialize(news, user)
            @news = news
            @user = user
          end

          def call
            broadcast(:invalid) unless @news.published?

            Decidim.traceability.perform_action!(:unpublish, @news, @user) do
              @news.unpublish!
            end

            broadcast(:ok)
          end
        end
      end
    end
  end
end
