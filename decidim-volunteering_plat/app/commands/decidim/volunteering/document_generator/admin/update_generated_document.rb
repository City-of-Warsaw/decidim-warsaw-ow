# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Command to update a generated document
        class UpdateGeneratedDocument < Decidim::Command
          def initialize(form, generated_document)
            @form = form
            @generated_document = generated_document
          end

          def call
            return broadcast(:invalid) if form.invalid?

            # Check if visibility is being changed from false to true
            was_invisible = !generated_document.visible_to_volunteers
            will_be_visible = form.visible_to_volunteers

            transaction do
              update_generated_document!
              log_action
            end

            # Send notification if document is being made visible
            send_document_shared_notification if was_invisible && will_be_visible

            broadcast(:ok, @generated_document)
          end

          private

          attr_reader :form, :generated_document

          def update_generated_document!
            Decidim.traceability.update!(
              generated_document,
              form.current_user,
              {
                custom_name: form.custom_name,
                valid_until: form.valid_until,
                visible_to_volunteers: form.visible_to_volunteers
              },
              visibility: "admin-only"
            )
          end

          def log_action
            Decidim.traceability.perform_action!(
              :update,
              generated_document,
              form.current_user,
              extra: {
                custom_name_changed: generated_document.custom_name_changed?,
                valid_until_changed: generated_document.valid_until_changed?,
                visible_to_volunteers_changed: generated_document.visible_to_volunteers_changed?
              }
            )
          end

          def send_document_shared_notification
            return unless generated_document.application&.user
            return unless generated_document.offer

            user = generated_document.application.user
            offer = generated_document.offer
            document_name = generated_document.display_name || 
                           generated_document.template.name[I18n.locale.to_s] || 
                           generated_document.template.name.values.first

            Decidim::EventsManager.publish(
              event: "decidim.events.volunteering.offers.new_offer_file",
              event_class: Decidim::Volunteering::Offers::Admin::Offers::NewOfferFileEvent,
              resource: offer,
              affected_users: [user],
              extra: {
                file_name: document_name,
                offer_title: offer.title,
                document_id: generated_document.id
              }
            )
          end
        end
      end
    end
  end
end
