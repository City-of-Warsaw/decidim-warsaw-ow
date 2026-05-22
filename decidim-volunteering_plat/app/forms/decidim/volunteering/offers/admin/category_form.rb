# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # This class holds a Form for category
        class CategoryForm < Decidim::Form
          include TranslatableAttributes

          translatable_attribute :title, String

          validates :title, translatable_presence: true
        end
      end
    end
  end
end
