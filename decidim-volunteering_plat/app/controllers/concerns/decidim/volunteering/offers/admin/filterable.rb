# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module Filterable
          extend ActiveSupport::Concern

          included do
            include Decidim::Volunteering::Admin::Filterable

            def base_query
              offers
            end

            def archived_offers
              offers.status_archived
            end

            def active_offers
              offers.where.not(status: [:archived, :deleted, :revision])
            end

            def deleted_offers
              offers.status_deleted
            end

            def applied_filter?
              ransack_params.slice(*filters).filter { |_, value| value.present? }.any?
            end

            def filters
              [
                :title_or_description_cont,
                :created_at_null,
                :status_eq,
                :created_at_dtgteq,
                :created_at_dtlteq,
                :decidim_volunteering_institution_id_eq,
                :registration_method_eq
              ]
            end

            def created_at_options
              [false, true].map { |value| [t("values.#{value}", scope: "decidim.admin.filters.created_at_null"), value] }
            end

            def status_options
              # Default implementation - should be overridden in controllers
              # This is a fallback that won't be used since each controller overrides this method
              []
            end

            def show_status_filter?
              # Default implementation - show status filter by default
              # Can be overridden in controllers to hide the filter
              true
            end

            def default_status_value
              # Default implementation - no default status value
              # Can be overridden in controllers to set a default status
              nil
            end

            def institution_options
              Decidim::Volunteering::Institutions::Institution.all.map do |organization|
                [organization.display_name.encode('UTF-8', invalid: :replace, undef: :replace), organization.id]
              end
            end

            def registration_method_options
              Decidim::Volunteering::Offer.registration_methods.map do |key, value|
                [t("decidim.volunteering.offers.registration_method.#{key}"), value]
              end
            end
          end
        end
      end
    end
  end
end
