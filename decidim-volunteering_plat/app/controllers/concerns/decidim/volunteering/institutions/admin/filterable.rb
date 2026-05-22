# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        module Filterable
          extend ActiveSupport::Concern

          included do
            include Decidim::Volunteering::Admin::Filterable

            helper_method :query

            def base_query
              institutions
            end

            def query
              @query ||= institutions.ransack(
                params[:q],
                auth_object: :admin
              )
            end

            def applied_filter?
              return false unless params[:q]
              params[:q].slice(*filters).any? { |_, value| value.present? }
            end

            def filters
              [
                :name_or_description_cont,
                :status_eq,
                :created_at_dtgteq,
                :created_at_dtlteq,
                :verification_date_null,
                :is_branch_eq
              ]
            end

            def status_options
              Decidim::Volunteering::Institutions::Institution.statuses.except('draft', 'deleted').map do |key, value|
                [t("activerecord.attributes.decidim/volunteering/accounts/institution.status_options.#{key}"), value]
              end
            end

            def created_at_options
              [false, true].map { |value| [t("decidim.admin.institutions.filters.values.created_at_null.#{value}"), value] }
            end

            def is_branch_options
              [
                [t("decidim.volunteering.admin.filters.values.is_branch_eq.false"), false],
                [t("decidim.volunteering.admin.filters.values.is_branch_eq.true"), true]
              ]
            end

            private

            def institutions
              Decidim::Volunteering::Institutions::Institution
                .active
                .where(decidim_organization_id: current_organization.id)
                .includes(:verifier)
                .unverified_first
            end

            def filtered_collection
              paginate(query.result)
            end
          end
        end
      end
    end
  end
end
