# frozen_string_literal: true

module Decidim
  class WelcomeNotificationEvent < Decidim::Events::SimpleEvent
    include TranslationsHelper

    # Override types to only include :email, excluding :notification
    # This disables in-app notifications while keeping email functionality
    self.types = [:email]

    delegate :organization, to: :user, prefix: false
    delegate :url_helpers, to: "Decidim::Core::Engine.routes"

    def subject
      Rails.logger.info { "[WelcomeNotificationEvent] subject called for user_id=#{user&.id} organization_id=#{organization&.id} locale=#{I18n.locale} is_volunteer=#{volunteer?}" }
      return volunteer_subject if volunteer?

      general_subject
    end

    def body
      Rails.logger.info { "[WelcomeNotificationEvent] body called for user_id=#{user&.id} organization_id=#{organization&.id} locale=#{I18n.locale} is_volunteer=#{volunteer?}" }
      return volunteer_body if volunteer?

      general_body
    end

    def email_subject
      Rails.logger.info { "[WelcomeNotificationEvent] email_subject called for user_id=#{user&.id} organization_id=#{organization&.id}" }
      subject
    end

    def email_greeting; end

    def email_intro
      Rails.logger.info { "[WelcomeNotificationEvent] email_intro called for user_id=#{user&.id} organization_id=#{organization&.id}" }
      body
    end

    def email_outro; end

    def resource_path
      nil
    end

    def resource_title
      nil
    end

    private

    def volunteer?
      user.respond_to?(:volunteer?) && user.volunteer?
    end

    def active_offers_count
      @active_offers_count ||= Decidim::Volunteering::Offer
                                 .where(organization: organization)
                                 .where(status: [:active])
                                 .individual_offer
                                 .count
    end

    def offers_url
      @offers_url ||= begin
                        protocol = Rails.application.config.force_ssl ? "https://" : "http://"
                        host = organization.host
                        path = Decidim::EngineRouter.main_proxy(Decidim::Volunteering::Offers::Engine).individuals_offers_path
                        "#{protocol}#{host}#{path}"
                      rescue => e
                        Rails.logger.error { "[WelcomeNotificationEvent] offers_url generation failed: #{e.message}" }
                        protocol = Rails.application.config.force_ssl ? "https://" : "http://"
                        "#{protocol}#{organization.host}/oferty/indywidualne"
                      end
    end

    def volunteer_subject
      I18n.t("decidim.events.core.welcome_notification.volunteer.subject")
    end

    def volunteer_body
      I18n.t(
        "decidim.events.core.welcome_notification.volunteer.body_html",
        offers_url: offers_url,
        offers_count: active_offers_count
      ).html_safe
    end

    def general_subject
      I18n.t("decidim.events.core.welcome_notification.general.subject")
    end

    def general_body
      I18n.t(
        "decidim.events.core.welcome_notification.general.body_html",
        name: user.name,
        organization: organization_name(organization),
        help_url: decidim_url + url_helpers.pages_path,
        badges_url: decidim_url + url_helpers.gamification_badges_path
      ).html_safe
    end

    def decidim_url
      @decidim_url ||= begin
                         protocol = Rails.application.config.force_ssl ? "https://" : "http://"
                         "#{protocol}#{organization.host}"
                       end
    end
  end
end
