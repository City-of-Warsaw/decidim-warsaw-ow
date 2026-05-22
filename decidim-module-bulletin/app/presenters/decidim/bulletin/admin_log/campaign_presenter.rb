# frozen_string_literal: true

module Decidim
  module Bulletin
    module AdminLog
      class CampaignPresenter < Decidim::Log::BasePresenter

        private

        def action_string
          case action
          when "create", "delete", "update"
            "decidim.bulletin.admin_log.campaign.#{action}"
          else
            super
          end
        end
      end
    end
  end
end
