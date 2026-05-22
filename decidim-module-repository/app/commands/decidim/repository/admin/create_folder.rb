# frozen_string_literal: true

module Decidim
  module Repository
    module Admin
      class CreateFolder < Decidim::Command

        def initialize(form)
          @form = form
        end

        def call
          return broadcast(:invalid) if form.invalid?

          transaction do
            create_folder
          end

          broadcast(:ok)
        end

        private

        def create_folder
          Decidim.traceability.create!(Decidim::Repository::Folder, form.current_user, attributes)
        end

        def attributes
          {
            title: form.title,
            user: form.current_user,
            organization: form.current_organization
          }
        end

        attr_reader :form, :user
      end
    end
  end
end
