# frozen_string_literal: true

module Decidim
  module Volunteering
    module Admin
      module Filterable
        extend ActiveSupport::Concern

        included do
          include Decidim::Admin::Filterable

          helper Decidim::Volunteering::Admin::FilterableHelper
        end
      end
    end
  end
end
