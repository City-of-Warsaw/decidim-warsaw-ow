module Decidim::Bulletin
  class CreateUnconfirmedSubscriptionCommand < Decidim::Command
    def initialize(form)
      @form = form
    end

    def call
      # Validate email format
      unless valid_email?(form.email)
        form.errors.add(:email, I18n.t("decidim.bulletin.content_blocks.bulletin_subscription.errors.email_invalid"))
        return broadcast(:invalid)
      end

      unless form.gdpr_accepted
        form.errors.add(:gdpr_accepted, I18n.t("decidim.bulletin.content_blocks.bulletin_subscription.errors.gdpr_accepted"))
        return broadcast(:invalid)
      end

      return broadcast(:invalid) if form.invalid?

      list = Decidim::Bulletin::List.find(form.bulletin_list_id)

      if list.nil?
        return broadcast(:invalid)
      end

      subscription = Decidim::Bulletin::ListSubscription.find_by(
        bulletin_list_id: list.id,
        email: form.email.downcase
      )
      if subscription && subscription.confirmed_at?
        return broadcast(:already_subscribed)
      end
      service = Decidim::Bulletin::BulletinListSubscriptionService.new
      subscription = service.subscribe_anonymous_user_to_list(
        form.email.downcase,
        form.gdpr_accepted,
        list
      )
      if subscription.nil?
        return broadcast(:invalid)
      end

      email_server = Decidim::Bulletin::EmailServer.find_by(id: list.email_server_id)
      confirm_subscription_url = Decidim::Bulletin::EmailUrlHelper.confirm_subscription_url(
        list.organization,
        subscription.subscribe_token
      )
      BulletinSubscriptionConfirmationMailer.send_subscription_confirmation_email(
        email_server,
        subscription.email,
        confirm_subscription_url,
      ).deliver_now

      broadcast(:ok)
    end

    private

    attr_reader :form

    def valid_email?(email)
      return false if email.blank?
      
      # Basic email regex validation
      email_regex = /\A[\w+\-.]+@[a-z\d\-]+(\.[a-z\d\-]+)*\.[a-z]+\z/i
      email.match?(email_regex)
    end

  end
end