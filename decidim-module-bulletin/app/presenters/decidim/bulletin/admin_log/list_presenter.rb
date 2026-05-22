# frozen_string_literal: true

module Decidim
  module Bulletin
    module AdminLog
      class ListPresenter < Decidim::Log::BasePresenter

        private

        def action_string
          case action
          when "create", "delete", "update"
            "decidim.bulletin.admin_log.list.#{action}"
          else
            super
          end
        end

        def diff_fields_mapping
          {
            name: :string,
            description: :i18n,
            visible_to_roles: "Decidim::Bulletin::AdminLog::ValueTypes::RolesPresenter"
          }
        end
      end
    end
  end
end
