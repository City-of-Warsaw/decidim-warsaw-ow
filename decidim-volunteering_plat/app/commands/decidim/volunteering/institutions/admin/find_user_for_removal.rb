# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        class FindUserForRemoval < Decidim::Command
          def initialize(user_id)
            @user_id = user_id
          end

          def call
            begin
              user = Decidim::User.find(user_id)
              broadcast(:ok, user: user)
            rescue ActiveRecord::RecordNotFound
              broadcast(:user_not_found)
            end
          end

          private

          attr_reader :user_id
        end
      end
    end
  end
end
