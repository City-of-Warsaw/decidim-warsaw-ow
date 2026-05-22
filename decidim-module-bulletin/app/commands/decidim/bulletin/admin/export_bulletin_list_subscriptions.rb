# frozen_string_literal: true

module Decidim
  module Bulletin
    module Admin
      # A command with all the business logic for exporting bulletin list subscriptions.
      class ExportBulletinListSubscriptions < Decidim::Command
        include Decidim::TranslationsHelper
        
        # Public: Initializes the command.
        #
        # bulletin_list - Current bulletin list
        # subscriptions - Subscriptions to export
        # form - A form object with the params.
        def initialize(bulletin_list, subscriptions, form)
          @bulletin_list = bulletin_list
          @subscriptions = subscriptions
          @form = form
        end

        # Executes the command. Broadcasts these events:
        #
        # - :ok when everything is valid.
        # - :invalid if the form wasn't valid and we couldn't proceed.
        #
        # Returns nothing.
        def call
          return broadcast(:invalid) unless form.valid?
          return broadcast(:no_data) if subscriptions.empty?

          # Generate filename with bulletin list name
          list_title = Decidim::Volunteering::Export::ExportHelper.sanitize_filename(
            bulletin_list.name || "lista_#{bulletin_list.id}"
          )
          
          export_service = Decidim::Bulletin::BulletinListSubscriptionsExportService.new(
            subscriptions,
            format: form.format,
            filename_base: "newsletter_#{list_title}_subskrybenci"
          )

          file_content = export_service.call

          broadcast(:ok, {
            content: file_content,
            filename: export_service.filename_with_extension,
            content_type: export_service.content_type
          })
        rescue => e
          Rails.logger.error "Bulletin export error: #{e.message}"
          Rails.logger.error e.backtrace.join("\n")
          broadcast(:error)
        end

        private

        attr_reader :form, :bulletin_list, :subscriptions
      end
    end
  end
end