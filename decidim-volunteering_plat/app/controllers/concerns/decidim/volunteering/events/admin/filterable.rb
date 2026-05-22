# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        module Filterable
          extend ActiveSupport::Concern

          included do
            include Decidim::Volunteering::Admin::Filterable

            def base_query
              events
            end

            def applied_filter?
              ransack_params.slice(*filters).filter { |_, value| value.present? }.any?
            end

            def filters
              [:title_or_description_cont, :published_at_null, :registration_method_eq, :created_at_dtgteq, :created_at_dtlteq]
            end

            def registration_method_options
              Decidim::Volunteering::Event.registration_methods.map do |key, value|
                [t("decidim.volunteering.events.registration_method.#{key}"), value]
              end
            end
          end
        end
      end
    end
  end
end
