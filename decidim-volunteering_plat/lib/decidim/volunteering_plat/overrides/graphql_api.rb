# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module Overrides
      # The GraphQL API (/api, /api/graphiql, /api/docs) is public in Decidim by default.
      # This application only calls it from the admin panel (dashboard metrics, space search),
      # while anonymous access allowed bulk downloads of every account (WUM-2799).
      module GraphqlApiAccess
        extend ActiveSupport::Concern

        included do
          before_action :ensure_graphql_api_access!
        end

        private

        # Same audience as the admin dashboard in this application: admins and user managers.
        def ensure_graphql_api_access!
          return if current_user&.admin? || current_user&.role?("user_manager")

          render json: { data: nil, errors: [{ message: "Access denied" }] },
                 status: current_user ? :forbidden : :unauthorized
        end
      end

      # Profiles are hidden (WUM-2327), so the API must not list or look up accounts either.
      # Prepended to Decidim::Core::UserEntityList (`users` field).
      module GraphqlUserList
        def call(*)
          Decidim::UserBaseEntity.none
        end
      end

      # Prepended to Decidim::Core::UserEntityFinder (`user` field).
      module GraphqlUserFinder
        def call(*)
          nil
        end
      end
    end
  end
end
