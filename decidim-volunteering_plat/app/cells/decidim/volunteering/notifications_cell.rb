# frozen_string_literal: true

module Decidim
  module Volunteering
    class NotificationsCell < Decidim::ViewModel
      include Decidim::CellsPaginateHelper
      include Decidim::Core::Engine.routes.url_helpers

      helper_method :notifications

      def show
        return render :validations if validation_messages.present?

        render :show
      end

      private

      def validation_messages
        return [] if notifications_with_resource.present?

        [t("decidim.notifications.no_notifications")]
      end

      def notifications_with_resource
        @notifications_with_resource ||= notifications.select(&:resource)
      end

      def notifications
        @notifications ||= model.notifications.includes(:resource).order(created_at: :desc).page(params[:page]).per(notifications_per_page)
      end

      # Page size chosen in the "results per page" selector. Without a choice it uses the selector default
      # (Decidim::Paginable::OPTIONS.first), so the selector and the list show the same number.
      def notifications_per_page
        value = params[:per_page].to_i
        Decidim::Paginable::OPTIONS.include?(value) ? value : Decidim::Paginable::OPTIONS.first
      end
    end
  end
end