# frozen_string_literal: true

module Decidim
  module Bulletin
    module AdminLog
      module ValueTypes
        class RolesPresenter < Decidim::Log::ValueTypes::DefaultPresenter

          def present
            return unless value.present?

            value.map { |role| I18n.t(role, scope: "decidim.admin.bulletin.lists.roles") }
          end
        end
      end
    end
  end
end
