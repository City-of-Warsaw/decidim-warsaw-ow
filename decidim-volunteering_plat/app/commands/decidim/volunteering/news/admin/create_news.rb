# frozen_string_literal: true

module Decidim
  module Volunteering
    module News
      module Admin
        class CreateNews < Decidim::Command

          include ::Decidim::AttachmentAttributesMethods

          attr_reader :form

          def initialize(form, organization, user)
            @form = form
            @organization = organization
            @user = user
          end

          def call
            return broadcast(:invalid) if form.invalid?

            PaperTrail.request(enabled: false) do
              if news.persisted?
                broadcast(:ok)
              else
                broadcast(:invalid)
              end
            end
          end

          private

          def news
            @news ||= Decidim.traceability.create(Decidim::Volunteering::News::News, @user, attributes)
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
              organization: @organization,
              author: @user,
              status: :active,
              highlight_position: form.highlight_position
            }.merge(
              attachment_attributes(:featured_image)
            )
          end
        end
      end
    end
  end
end
