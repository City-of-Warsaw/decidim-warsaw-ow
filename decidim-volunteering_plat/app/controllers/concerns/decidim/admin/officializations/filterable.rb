# frozen_string_literal: true

module Decidim
  module Admin
    module Officializations
      module Filterable
        extend ActiveSupport::Concern

        included do
          include Decidim::Admin::Filterable

          private

          def base_query
            collection
          end

          def search_field_predicate
            :email_or_additional_data_first_name_or_additional_data_last_name_cont
          end

          def query
            @query ||= base_query.ransack(
              ransack_params,
              search_context: :admin,
              auth_object: current_user
            )
          end

          def filters_with_values
            {
              blocked_at_null: %w(false true),
              with_role: %w(vplat_organizer vplat_partner vplat_volunteer)
            }
          end

          def filters
            [:blocked_at_null, :with_role]
          end
        end
      end
    end
  end
end
