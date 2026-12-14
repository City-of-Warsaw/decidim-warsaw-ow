# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class UpdateNews < Decidim::Command

          include ::Decidim::AttachmentAttributesMethods

          attr_reader :form

          def initialize(form, news)
            @form = form
            @news = news
          end

          def call
            return broadcast(:invalid) if form.invalid?

            update_news

            if @news.valid?
              broadcast(:ok)
            else
              broadcast(:invalid)
            end

          end

          private

          def update_news
            @news.assign_attributes(attributes)
            save_news if @news.valid?
          end

          def save_news
            transaction do
              @news.save!
              Decidim.traceability.perform_action!(:update, @news, form.current_user) do
                @news
              end
            end
          end

          def attributes
            {
              title: form.title,
              body: form.body,
              lead: form.lead,
              slug: form.slug,
              visibility_start_date: form.visibility_start_date,
              visibility_end_date: form.visibility_end_date,
              meta_title: form.meta_title,
              meta_description: form.meta_description,
              organization: form.organization,
              author: form.current_user,
              status: @news.status,
              highlight_position: form.highlight_position
            }.merge(
              attachment_attributes(:featured_image),
            )
          end
        end
      end
    end
  end
end
