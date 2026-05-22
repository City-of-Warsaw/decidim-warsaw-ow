# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        class ManagableEvents < Decidim::Query

          def self.for(user)
            new(user).query
          end

          def initialize(user)
            @user = user
          end

          def query
            base_query = Decidim::Volunteering::Event.where(organization: @user.organization)
                                                     .active
                                                     .order(created_at: :desc)
            base_query = base_query.where(user: @user) unless @user.admin?
            base_query
          end
        end
      end
    end
  end
end
