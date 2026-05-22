# frozen_string_literal: true

module Decidim
  module Volunteering
    module Shared
      class ShapeCell < Decidim::ViewModel

        def show
          render model
        end

        def class_names
          options[:class]
        end
      end
    end
  end
end
