module Decidim
  module Bulletin
    module Admin
      class ListForm < Decidim::Form
        include Decidim::TranslatableAttributes

        attribute :id, Integer
        attribute :name, String
        attribute :current_organization, Decidim::Organization
        translatable_attribute :description, String
        attribute :is_system, Boolean
        attribute :email_server_id, Integer
        attribute :visible_to_roles, [String]
        validates :name, presence: true
        validate :email_server_exists
        validate :lists_with_name_exists
        validate :validate_visible_to_roles

        def map_model(model)
          self.id = model.id
          self.name = model.name
          self.description = model.description
          self.is_system = model.is_system
          self.email_server_id = model.email_server_id
          self.visible_to_roles = model.visible_to_roles || []
        end

        def email_servers
          @email_servers ||= if current_organization
                               Decidim::Bulletin::EmailServer.where(organization: current_organization)
                             else
                               Decidim::Bulletin::EmailServer.all
                             end
        end

        def email_server
          @email_server ||= email_servers.find_by(id: email_server_id)
        end

        def email_server_exists
          errors.add(:email_server_id, :required) unless email_server
        end

        def lists_with_name_exists
          return if name.blank? || current_organization.nil?

          existing = Decidim::Bulletin::List.find_by(name:, organization: current_organization)
          errors.add(:name, :list_name_not_unique) if existing && (id.nil? || existing.id != id)
        end

        def can_edit_name
          id == 0 || !is_system
        end

        def can_edit_is_system
          id == 0 || !is_system
        end

        # Get available roles for multiselect
        def available_roles
          Decidim::Bulletin::List.available_roles
        end

        # Validate that visible_to_roles only contains valid roles
        def validate_visible_to_roles
          return if visible_to_roles.blank?

          # Remove blank/nil values
          self.visible_to_roles = Array(visible_to_roles).reject(&:blank?)

          # Check if all roles are valid
          invalid_roles = visible_to_roles - available_roles

          if invalid_roles.any?
            errors.add(:visible_to_roles, I18n.t("decidim.admin.bulletin.lists.invalid_roles",
                                                 roles: invalid_roles.join(", ")))
          end
        end
      end
    end
  end
end
