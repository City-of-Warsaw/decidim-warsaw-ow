# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # A command with all the business logic for exporting accepted volunteers.
        class ExportAcceptedVolunteers < Decidim::Command
          include Decidim::TranslationsHelper
          
          # Public: Initializes the command.
          #
          # offer - Current offer
          # form - A form object with the params.
          def initialize(offer, form)
            @offer = offer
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

            volunteers_to_export = determine_volunteers_to_export
            return broadcast(:no_data) if volunteers_to_export.empty?

            # Generate filename with offer title instead of ID
            offer_title = Decidim::Volunteering::Export::ExportHelper.sanitize_filename(
              translated_attribute(offer.title)
            )
            
            export_service = Decidim::Volunteering::Accounts::AcceptedVolunteersExportService.new(
              volunteers_to_export,
              format: form.format,
              filename_base: "oferta_#{offer_title}_zaakceptowani",
              offer: offer
            )

            file_content = export_service.call

            broadcast(:ok, {
              content: file_content,
              filename: export_service.filename_with_extension,
              content_type: export_service.content_type
            })
          rescue => e
            Rails.logger.error "Export error: #{e.message}"
            Rails.logger.error e.backtrace.join("\n")
            broadcast(:error)
          end

          private

          attr_reader :form, :offer

          def determine_volunteers_to_export
            case form.export_type
            when 'all'
              all_accepted_volunteers
            when 'filtered'
              filtered_accepted_volunteers
            when 'selected'
              selected_accepted_volunteers
            else
              Decidim::Volunteering::Offers::OfferApplication.none
            end
          end

          def all_accepted_volunteers
            Decidim::Volunteering::Accounts::ProfileNameOrder.order_relation(
              offer.applications.joins(:user).includes(user: [:additional_data]).where(application_status: "accepted"),
              last_name: ->(application) { application.user&.additional_data&.last_name },
              first_name: ->(application) { application.user&.additional_data&.first_name }
            ).includes(user: [:additional_data])
          end

          def filtered_accepted_volunteers
            # Use the filtered collection passed from the controller
            form.filtered_collection || all_accepted_volunteers
          end

          def selected_accepted_volunteers
            all_accepted_volunteers.where(id: form.selected_ids)
          end
        end
      end
    end
  end
end
