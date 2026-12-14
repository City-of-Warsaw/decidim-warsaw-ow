# frozen_string_literal: true

module Decidim
  module Volunteering
    # Ransack 4 allowlists the columns, ransackers, and associations a model
    # can be filtered by. Admin and public filters in this platform search
    # those fields directly.
    module Ransackable
      extend ActiveSupport::Concern

      # Columns never searchable through q[...]: secrets and personal identifiers. Without this a crafted parameter
      # (e.g. q[applications_user_encrypted_password_start]) reveals them character by character (WUM-2825).
      SENSITIVE_ATTRIBUTES = /password|token|secret|salt|encrypted|pesel|passport|residence_card|birth_date|sign_in_ip|session/

      class_methods do
        def ransackable_attributes(_auth_object = nil)
          authorizable_ransackable_attributes.grep_v(SENSITIVE_ATTRIBUTES)
        end

        def ransackable_associations(_auth_object = nil)
          authorizable_ransackable_associations
        end
      end
    end
  end
end
