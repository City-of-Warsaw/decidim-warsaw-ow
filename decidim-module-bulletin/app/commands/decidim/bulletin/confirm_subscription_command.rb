module Decidim::Bulletin
  class ConfirmSubscriptionCommand < Decidim::Command
    def initialize(token)
      @token = token
      @subscription = Decidim::Bulletin::ListSubscription.find_by(subscribe_token: token)
    end

    def call
      return broadcast(:not_found) unless subscription

      if subscription.confirmed_at != nil
        return broadcast(:already_confirmed)
      end

      service = Decidim::Bulletin::BulletinListSubscriptionService.new
      service.confirm_subscription(subscription)

      broadcast(:ok)
    rescue ActiveRecord::RecordNotFound
      broadcast(:not_found)
    end

    private

    attr_reader :subscription
  end
end