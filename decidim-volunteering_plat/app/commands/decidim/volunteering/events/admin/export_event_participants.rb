# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        # A command with all the business logic for exporting event participants.
        class ExportEventParticipants < Decidim::Command
          include Decidim::TranslationsHelper
          
          # Public: Initializes the command.
          #
          # event - Current event
          # form - A form object with the params.
          def initialize(event, form)
            @event = event
            @form = form
          end

          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid.
          # - :invalid if the form wasn't valid and we couldn't proceed.
          # - :no_data when there are no participants to export.
          # - :error when something went wrong.
          #
          # Returns nothing.
          def call
            return broadcast(:invalid) unless form.valid?

            participants_to_export = determine_participants_to_export
            return broadcast(:no_data) if participants_to_export.empty?

            # Generate filename with event title
            event_title = Decidim::Volunteering::Export::ExportHelper.sanitize_filename(
              translated_attribute(event.title)
            )

            export_service = Decidim::Volunteering::Events::EventParticipantsExportService.new(
              participants_to_export,
              format: form.format,
              filename_base: "wydarzenie_#{event_title}_uczestnicy",
              event: event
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

          attr_reader :form, :event

          def determine_participants_to_export
            scope = case form.export_type
                    when "selected"
                      return Decidim::Volunteering::Events::EventApplication.none if form.selected_ids.blank?

                      event.applications.where(id: form.selected_ids).includes(:user)
                    else
                      event.applications.includes(:user)
                    end

            Decidim::Volunteering::Offers::OfferApplicationNameOrder.order_relation(
              scope,
              attribute: :last_name,
              secondary: :first_name
            ).includes(:user)
          end
        end
      end
    end
  end
end
