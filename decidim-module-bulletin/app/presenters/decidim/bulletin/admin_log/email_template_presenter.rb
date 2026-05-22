# frozen_string_literal: true

module Decidim
  module Bulletin
    module AdminLog
      class EmailTemplatePresenter < Decidim::Log::BasePresenter

        private

        def action_string
          case action
          when "create", "delete", "update"
            "decidim.bulletin.admin_log.email_template.#{action}"
          else
            super
          end
        end
      end
    end
  end
end
