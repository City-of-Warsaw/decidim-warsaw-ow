# frozen_string_literal: true

module Decidim
  module Bulletin
    module Admin
      # Form object for managing email templates
      class EmailTemplateForm < Decidim::Form
        attribute :id, Integer
        attribute :name, String
        attribute :html_content, String
        attribute :current_organization, Decidim::Organization

        validates :name, presence: true
        validates :html_content, presence: true
        validate :template_with_name_exists

        # Maps attributes from the model
        def map_model(model)
          self.id = model.id
          self.name = model.name
          self.html_content = model.html_content
        end

        # Validates that the template name is unique
        def template_with_name_exists
          return if name.blank?

          existing = Decidim::Bulletin::EmailTemplate.find_by(name:)
          errors.add(:name, :template_name_not_unique) if existing && (id.nil? || existing.id != id)
        end
      end
    end
  end
end
