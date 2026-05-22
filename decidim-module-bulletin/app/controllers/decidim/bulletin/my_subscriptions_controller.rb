# frozen_string_literal: true

module Decidim
  module Bulletin
    # This controller allows users to manage their newsletter list subscriptions
    class MySubscriptionsController < Decidim::ApplicationController
      include Decidim::UserProfile
      layout  "layouts/decidim/user_profile"
      before_action :authenticate_user!

      def show
        enforce_permission_to :read, :user, current_user: current_user
        @form = form(MySubscriptionsForm).from_model(current_user)
      end

      def update
        enforce_permission_to :update, :user, current_user: current_user

        @form = form(MySubscriptionsForm).from_params(params)
        
        UpdateUserNewsletterSubscriptionsCommand.call(@form, current_user) do
          on(:ok) do
            flash[:notice] = t("update.success", scope: "decidim.bulletin.my_subscriptions")
            redirect_to decidim_bulletin.my_subscriptions_path
          end

          on(:invalid) do
            flash.now[:alert] = t("update.error", scope: "decidim.bulletin.my_subscriptions")
            render :show
          end
        end
      end


    end
  end
end
