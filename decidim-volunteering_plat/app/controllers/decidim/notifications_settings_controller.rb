# frozen_string_literal: true

module Decidim
  # The controller to handle the user's notifications settings page.
  class NotificationsSettingsController < Decidim::ApplicationController
    include Decidim::UserProfile
    
    helper Decidim::VolunteeringPlat::TagsHelper

    def show
      enforce_permission_to(:read, :user, current_user:)
      @notifications_settings = form(NotificationsSettingsFormNew).from_model(current_user)
      load_offer_subscription
    end

    def update
      enforce_permission_to(:update, :user, current_user:)
      @notifications_settings = form(NotificationsSettingsFormNew).from_params(params)

      Rails.logger.info "params: #{params.inspect}"
      Rails.logger.info "notifications_settings: #{@notifications_settings.volunteering_notification_settings.inspect}"

      UpdateNotificationSettingsNew.call(@notifications_settings) do
        on(:ok) do
          flash.now[:notice] = t("notifications_settings.update.success", scope: "decidim")
          load_offer_subscription
          render action: :show
        end

        on(:invalid) do
          flash.now[:alert] = t("notifications_settings.update.error", scope: "decidim")
          load_offer_subscription
          render action: :show, status: :unprocessable_entity
        end
      end
    end

    private

    def load_offer_subscription
      return unless current_user.volunteer?
      
      subscriber = Decidim::Volunteering::Offers::OfferSubscriber.find_by(user: current_user)
      @offer_subscription = subscriber&.offer_subscription if subscriber&.offer_subscription&.confirmed_at.present?
      
      if @offer_subscription
        @offer_subscription_form = form(Decidim::Volunteering::Offers::OffersSubscriptionForm).from_model(@offer_subscription)
      else
        # Initialize empty form for volunteers without subscription
        @offer_subscription_form = form(Decidim::Volunteering::Offers::OffersSubscriptionForm).from_params({})
      end
    end

    # Helper method to check if user has specific role
    def user_has_role?(role)
      current_user.roles.include?(Decidim::VolunteeringPlat.role(role))
    end

    # Helper method to get user's primary role for notification settings
    def user_primary_role
      return "admin" if current_user.admin?
      return "organizer" if current_user.organizer?
      return "partner" if current_user.partner?
      return "volunteer" if current_user.volunteer?

      "user"
    end
  end
end
