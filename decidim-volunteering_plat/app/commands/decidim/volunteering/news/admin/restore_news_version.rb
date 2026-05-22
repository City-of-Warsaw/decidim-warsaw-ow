# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class RestoreNewsVersion < Decidim::Command

          def initialize(current_news, version, user)
            @current_news = current_news
            @version = version
            @user = user
          end

          def call
            PaperTrail.request(enabled: false) do

              return broadcast(:invalid) unless @version.item_id == @current_news.id

              Decidim.traceability.perform_action!(:restore_version, @current_news, @version, @user) do
                transaction do
                  restore_news_version
                  remove_news_version
                end
              end
            end
            broadcast(:ok)
          end

          private

          def restore_news_version
            @current_news.attributes = @current_news.attributes.merge(news_attributes)
            @current_news.save!
          end

          def remove_news_version
            @version.destroy!
          end

          def news_attributes
            {
              title: previous_news.title,
              body: previous_news.body,
              slug: previous_news.slug,
              visibility_start_date: previous_news.visibility_start_date,
              visibility_end_date: previous_news.visibility_end_date,
              meta_title: previous_news.meta_title,
              meta_description: previous_news.meta_description
            }
          end

          def previous_news
            @previous_news ||= @version.reify
          end
        end
      end
    end
  end
end
