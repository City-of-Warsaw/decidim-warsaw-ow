# frozen_string_literal: true

module Decidim
  module Repository
    module Admin
      class CreateFile < Decidim::Command

        def initialize(form)
          @form = form
        end

        def call
          return broadcast(:invalid) if form.invalid?

          file = Decidim::Repository::File.new(attributes)

          if file.invalid?
            @form.errors.add(:file, file.errors[:file])
            return broadcast(:invalid)
          end

          transaction do
            create_file!
          end

          broadcast(:ok)
        end

        private

        def create_file!
          Decidim.traceability.create!(Decidim::Repository::File, form.current_user, attributes)
        end

        def attributes
          {
            title: form.title,
            description: form.description,
            alt: form.alt,
            copyright: form.copyright,
            author: form.author,
            user: form.current_user,
            organization: form.current_organization,
            decidim_repository_folder_id: form.decidim_repository_folder_id,
            file: form.file
          }
        end

        attr_reader :form, :user
      end
    end
  end
end
