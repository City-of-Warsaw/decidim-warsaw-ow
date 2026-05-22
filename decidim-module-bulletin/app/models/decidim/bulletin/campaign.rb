module Decidim::Bulletin
  class Campaign < ApplicationRecord
    self.table_name = "decidim_bulletin_campaigns"

    include Decidim::Loggable

    belongs_to :organization, foreign_key: "decidim_organization_id", class_name: "Decidim::Organization"
    has_many :email_events, class_name: "Decidim::Bulletin::CampaignEmailEvent", dependent: :destroy

    def can_edit
      return false if pending? || queued? || delivered?

      true
    end

    def can_delete
      return false if pending? || queued?

      true
    end

    enum :status, {
      draft: "draft",
      queued: "queued",
      pending: "pending",
      delivered: "delivered"
    }

    def self.log_presenter_class_for(_log)
      Decidim::Bulletin::AdminLog::CampaignPresenter
    end

    # Get a presenter with campaign statistics
    def stats
      @stats ||= Decidim::Bulletin::Admin::CampaignStatsPresenter.new(self)
    end

    # Delegate statistics methods to the presenter
    delegate :sent_count, :unique_opens, :unique_clicks, :link_clicks, to: :stats
  end
end
