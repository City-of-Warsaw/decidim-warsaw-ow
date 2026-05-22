# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # This class holds a Form for tasks
        class TaskForm < Decidim::Form
          include TranslatableAttributes

          translatable_attribute :title, String
          attribute :deleted, Boolean, default: false

          validates :title, translatable_presence: true, unless: :deleted

          def to_param
            return id if id.present?

            "offer-task-id"
          end
        end
      end
    end
  end
end
