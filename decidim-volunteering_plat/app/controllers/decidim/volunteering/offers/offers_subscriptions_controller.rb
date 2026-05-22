# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OffersSubscriptionsController < ApplicationController

        def create
          @offers_subscription_form = form(OffersSubscriptionForm).from_params(params)
          
          # Check if this is an update for logged-in user with existing subscription
          if current_user && existing_subscription
            update
          else
            CreateOfferSubscription.call(@offers_subscription_form) do
              on(:ok) do
                @is_logged_user = current_user.present?
                render :create, formats: :js
              end
              
              on(:invalid) do
                render :create, formats: :js, status: :unprocessable_entity
              end
            end
          end
        end

        def update
          @offers_subscription_form = form(OffersSubscriptionForm).from_params(params)
          
          UpdateOfferSubscription.call(existing_subscription, @offers_subscription_form) do
            on(:ok) do
              if request.xhr?
                # AJAX request from offers page
                # Reload subscription data for the partial
                load_subscription_data
                render :update, formats: :js
              else
                # Regular request from notifications settings page
                flash[:notice] = t("subscription_updated", scope: "decidim.volunteering.offers.offers_subscription")
                redirect_to decidim.notifications_settings_path
              end
            end
            
            on(:invalid) do
              if request.xhr?
                render :create, formats: :js, status: :unprocessable_entity
              else
                flash[:alert] = t("errors.messages.error")
                redirect_to decidim.notifications_settings_path
              end
            end
          end
        end

        def confirm
          confirmation_token = params[:token]

          subscription = Decidim::Volunteering::Offers::OfferSubscription.find_by(confirmation_token: )

          raise ActionController::RoutingError, "Not Found" unless subscription

          ConfirmOfferSubscription.call(confirmation_token) do
            on(:ok) do
              render :subscribe_success
            end

            on(:invalid) do |message|
              render :subscribe_error, locals: { error_message: message }
            end
          end
        end

        def unsubscribe
          token = params[:token]

          subscription = Decidim::Volunteering::Offers::OfferSubscription.find_by(unsubscribe_token: token)

          raise ActionController::RoutingError, "Not Found" unless subscription

          DestroyOffersSubscription.call(subscription)
        end

        def destroy
          # Destroy subscription for logged-in user
          subscription = existing_subscription
          
          unless subscription
            flash[:alert] = t("errors.messages.not_found", scope: "decidim")
            redirect_to decidim.notifications_settings_path and return
          end

          DestroyOffersSubscription.call(subscription) do
            on(:ok) do
              flash[:notice] = t("subscription_deleted", scope: "decidim.volunteering.offers.offers_subscription")
              redirect_to decidim.notifications_settings_path
            end

            on(:invalid) do
              flash[:alert] = t("errors.messages.error", scope: "decidim")
              redirect_to decidim.notifications_settings_path
            end
          end
        end

        private

        def existing_subscription
          return nil unless current_user
          
          subscriber = Decidim::Volunteering::Offers::OfferSubscriber.find_by(user: current_user)
          subscriber&.offer_subscription if subscriber&.offer_subscription&.confirmed_at.present?
        end
        
        def load_subscription_data
          @existing_subscription = existing_subscription
          if @existing_subscription
            @offers_subscription_form = form(OffersSubscriptionForm).from_model(@existing_subscription)
            Rails.logger.info "DEBUG: Subscription form loaded - categories: #{@offers_subscription_form.categories.inspect}, districts: #{@offers_subscription_form.districts.inspect}, offer_type: #{@offers_subscription_form.offer_type.inspect}"
          end
        end

        def subscription
          @subscription ||= Decidim::Volunteering::Offers::OfferSubscription.find_by(unsubscribe_token: params[:token])
        end
      end
    end
  end
end
