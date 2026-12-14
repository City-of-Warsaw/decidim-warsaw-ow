# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # A command with all the business logic for exporting event block registrations.
        class ExportEventBlockRegistrations < Decidim::Command
          include Decidim::TranslationsHelper
          
          # Public: Initializes the command.
          #
          # offer_event_block - Current offer event block
          # form - A form object with the params.
          def initialize(offer_event_block, form)
            @offer_event_block = offer_event_block
            @form = form
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid.
          # - :invalid if the form wasn't valid and we couldn't proceed.
          # - :no_data when there are no registrations to export.
          # - :error when something went wrong.
          #
          # Returns nothing.
          def call
            return broadcast(:invalid) unless form.valid?

            registrations_to_export = determine_registrations_to_export
            return broadcast(:no_data) if registrations_to_export.empty?

            # Generate filename with block title instead of ID
            block_title = Decidim::Volunteering::Export::ExportHelper.sanitize_filename(
              translated_attribute(offer_event_block.title)
            )

            export_service = Decidim::Volunteering::Accounts::EventRegistrationsExportService.new(
              registrations_to_export,
              format: form.format,
              filename_base: "blok_#{block_title}_rejestracje",
              event: offer_event_block.offer_event,
              offer: offer_event_block.offer_event.offer,
              block: offer_event_block
            )

            file_content = export_service.call

            broadcast(:ok, {
              content: file_content,
              filename: export_service.filename_with_extension,
              content_type: export_service.content_type
            })
          rescue => e
            Rails.logger.error "Export failed: #{e.message}"
            broadcast(:error)
          end

          private

          attr_reader :form, :offer_event_block

          def determine_registrations_to_export
            scope = case form.export_type
                    when 'selected'
                      return Decidim::Volunteering::Offers::OfferEventBlockRegistration.none if form.selected_ids.empty?

                      offer_event_block.offer_event_block_registrations.where(id: form.selected_ids)
                    else
                      offer_event_block.offer_event_block_registrations
                    end

            Decidim::Volunteering::Accounts::ProfileNameOrder.order_relation(
              scope.includes(offer_application: [user: :additional_data]),
              last_name: ->(registration) { registration.offer_application&.user&.additional_data&.last_name },
              first_name: ->(registration) { registration.offer_application&.user&.additional_data&.first_name }
            ).includes(offer_application: [user: :additional_data])
          end
        end
      end
    end
  end
end
