# frozen_string_literal: true

module Decidim
  module Bulletin
    class UnsubscribeController < Decidim::ApplicationController
      skip_before_action :store_current_location
      
      def show
        @subscription = Decidim::Bulletin::ListSubscription.find_by!(
          unsubscribe_token: params[:token]
        )
        
        unless @subscription.unsubscribed?
          @subscription.unsubscribe!
        end
        
        @unsubscribed = true
      rescue ActiveRecord::RecordNotFound
        @unsubscribed = false
      end
    end
  end
end
