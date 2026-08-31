# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      module UserMessagesFilterable
        extend ActiveSupport::Concern

        included do
          include Decidim::Volunteering::Admin::Filterable

          def filters
            []
          end

          def search_field_predicate
            :search
          end
        end
      end
    end
  end
end
