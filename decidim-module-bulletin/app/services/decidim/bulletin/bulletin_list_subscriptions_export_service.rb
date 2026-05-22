# frozen_string_literal: true

module Decidim
  module Bulletin
    # Service for exporting bulletin list subscriptions data
    class BulletinListSubscriptionsExportService
      include ActionView::Helpers::TranslationHelper

      attr_reader :subscriptions, :format, :filename_base

      def initialize(subscriptions, format:, filename_base: 'newsletter_subscriptions')
        @subscriptions = subscriptions
        @format = format
        @filename_base = filename_base
      end

      def call
        export_data = prepare_export_data
        
        Decidim::DataExportService.new(
          data: export_data[:rows],
          headers: export_data[:headers],
          format: format,
          filename: filename_with_timestamp
        ).call
      end

      def content_type
        Decidim::DataExportService.new(
          data: [],
          headers: [],
          format: format,
          filename: filename_base
        ).content_type
      end

      def filename_with_extension
        export_service = Decidim::DataExportService.new(
          data: [],
          headers: [],
          format: format,
          filename: filename_with_timestamp
        )
        export_service.filename_with_extension
      end

      private

      def prepare_export_data
        {
          headers: export_headers,
          rows: export_rows
        }
      end

      def export_headers
        [
          I18n.t('first_name', scope: 'decidim.admin.bulletin.lists.subscriptions'),
          I18n.t('last_name', scope: 'decidim.admin.bulletin.lists.subscriptions'),
          I18n.t('email', scope: 'decidim.admin.bulletin.lists.subscriptions'),
          I18n.t('gdpr', scope: 'decidim.admin.bulletin.lists.subscriptions'),
          I18n.t('confirmed', scope: 'decidim.admin.bulletin.lists.subscriptions'),
          I18n.t('subscription_date', scope: 'decidim.admin.bulletin.lists.subscriptions')
        ]
      end

      def export_rows
        subscriptions.map do |subscription|
          [
            subscription.display_first_name || '',
            subscription.display_last_name || '',
            subscription.display_email,
            subscription.display_gdpr_accepted ? "Tak" : "Nie",
            subscription.confirmed_at ? "Tak" : "Nie",
            format_subscription_date(subscription)
          ]
        end
      end

      def filename_with_timestamp
        timestamp = Time.current.strftime('%Y%m%d_%H%M%S')
        "#{filename_base}_#{timestamp}"
      end

      def format_subscription_date(subscription)
        return '' unless subscription.created_at
        subscription.created_at.strftime('%Y-%m-%d %H:%M')
      rescue
        ''
      end
    end
  end
end