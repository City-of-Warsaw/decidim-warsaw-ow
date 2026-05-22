# frozen_string_literal: true

module Decidim
  module Bulletin
    class SubscriptionController < Decidim::ApplicationController
      include Decidim::FormFactory

      invisible_captcha only: :subscribe, on_spam: :spam_detected

      def subscribe
        @form = form(Decidim::Bulletin::AnonymousSubscriptionForm).from_params(params)

        CreateUnconfirmedSubscriptionCommand.call(@form) do |on|
          on(:ok) do
            flash[:notice] = t("success", scope: "decidim.bulletin.subscription")
          end
          on(:invalid) do
            flash[:alert] = t("error", scope: "decidim.bulletin.subscription")
          end
          on(:already_subscribed) do
            flash[:alert] = t("already_subscribed", scope: "decidim.bulletin.subscription")
          end
        end

        respond_to do |format|
          format.html { redirect_back(fallback_location: decidim.root_path) }
          format.js { render :subscribe }
        end
      end

      def confirm
        ConfirmSubscriptionCommand.call(params[:token]) do |on|
          on(:ok) do
            flash[:notice] = t("success", scope: "decidim.bulletin.subscription.confirm")
          end
          on(:not_found) do
            flash[:alert] = t("not_found", scope: "decidim.bulletin.subscription.confirm")
          end
          on(:already_confirmed) do
            flash[:notice] = t("already_confirmed", scope: "decidim.bulletin.subscription.confirm")
          end
        end
        return redirect_to decidim.root_path if request.format.html?
      end

      def spam_detected
        flash[:alert] = t("spam_detected", scope: "decidim.bulletin.subscription")
        respond_to do |format|
          format.html { redirect_back(fallback_location: decidim.root_path) }
          format.js { render :subscribe }
        end
      end

    end
  end
end
