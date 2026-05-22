# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # A command with all the business logic for exporting individual applications.
        class ExportIndividualApplications < Decidim::Command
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

            applications_to_export = determine_applications_to_export
            return broadcast(:no_data) if applications_to_export.empty?

            # Generate filename with offer title instead of ID
            offer_title = Decidim::Volunteering::Export::ExportHelper.sanitize_filename(
              translated_attribute(offer.title)
            )
            
            export_service = Decidim::Volunteering::Accounts::VolunteerApplicationsExportService.new(
              applications_to_export,
              format: form.format,
              filename_base: "oferta_#{offer_title}_rekrutacja",
              offer: offer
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

          attr_reader :form, :offer

          def determine_applications_to_export
            case form.export_type
            when 'selected'
              if form.selected_ids.any?
                Decidim::Volunteering::Offers::OfferApplication.where(
                  id: form.selected_ids,
                  decidim_volunteering_offer_id: offer.id
                )
              else
                Decidim::Volunteering::Offers::OfferApplication.none
              end
            when 'filtered'
              form.filtered_collection
            else # 'all'
              Decidim::Volunteering::Offers::OfferApplication.where(decidim_volunteering_offer_id: offer.id)
            end
          end
        end
      end
    end
  end
end
