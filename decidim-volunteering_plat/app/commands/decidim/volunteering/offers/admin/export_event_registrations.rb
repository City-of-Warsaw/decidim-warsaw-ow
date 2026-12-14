# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # A command with all the business logic for exporting event registrations.
        class ExportEventRegistrations < Decidim::Command
          include Decidim::TranslationsHelper
          
          # Public: Initializes the command.
          #
          # offer_event - Current offer event
          # form - A form object with the params.
          def initialize(offer_event, form)
            @offer_event = offer_event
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

            # Generate filename with event title instead of ID
            event_title = Decidim::Volunteering::Export::ExportHelper.sanitize_filename(
              translated_attribute(offer_event.title)
            )

            export_service = Decidim::Volunteering::Accounts::EventRegistrationsExportService.new(
              registrations_to_export,
              format: form.format,
              filename_base: "wydarzenie_#{event_title}_rejestracje",
              event: offer_event,
              offer: offer_event.offer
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

          attr_reader :form, :offer_event

          def determine_registrations_to_export
            case form.export_type
            when 'selected'
              return [] if form.selected_ids.empty?

              registrations_sorted(offer_event.registrations.where(id: form.selected_ids))
            else
              registrations_sorted(offer_event.registrations)
            end
          end

          def registrations_sorted(scope)
            registrations = scope.includes(offer_application: [user: :additional_data]).to_a
            deduped = registrations.group_by(&:decidim_volunteering_offer_application_id).values.map(&:first)
            Decidim::Volunteering::Accounts::ProfileNameOrder.sort_records(
              deduped,
              last_name: ->(registration) { registration.offer_application&.user&.additional_data&.last_name },
              first_name: ->(registration) { registration.offer_application&.user&.additional_data&.first_name }
            )
          end
        end
      end
    end
  end
end
