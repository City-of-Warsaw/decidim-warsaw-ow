# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        class CloneEvent < Decidim::Command

          include ActsAsEventCrud
          include ::Decidim::GalleryMethods
          include ::Decidim::MultipleAttachmentsMethods
          include Decidim::Volunteering::Forms::RegistrationFormCreator

          # Initializes the command
          #
          # form - A form object with the params.
          # event - An event we want to duplicate
          def initialize(form, questionnaire_form, event, user)
            @form = form
            @event = event
            @questionnaire_form = questionnaire_form
            # Don't assign @questionnaire here - it will be created in process_registration_questionnaire
            # for the new copied_event. Assigning event.questionnaire would cause validation issues
            # because questions_editable? would check answers from the original event.
            @questionnaire = nil
            @copied_event = nil
            @user = user
          end

          attr_reader :form, :copied_event

          # Executes the command. Broadcasts these events:
          #
          # - :ok when everything is valid.
          # - :invalid if the form was not valid and we could not proceed.
          #
          # Returns nothing.
          def call

            set_questionnaire_base_fields

            if form.invalid?
              return broadcast(:invalid)
            end

            # Skip early questionnaire validation for cloning events
            # The questionnaire will be created fresh and validated in process_registration_questionnaire
            # Validating here would fail because question IDs refer to the original event's questions
            if @questionnaire_form.invalid?
              return broadcast(:invalid)
            end

            Decidim.traceability.perform_action!(:duplicate, @event, @user) do
              transaction do
                @attached_to = copy_event

                copy_event_image
                copy_extra_sponsorships

                copy_event_attachments
                build_attachments if process_attachments?
                create_attachments if process_attachments?

                copy_event_gallery
                build_gallery if process_gallery?
                create_gallery if process_gallery?

                process_registration_questionnaire
              end

              broadcast(:ok, @copied_event)
            end
          end

          def questionnaire_for = copied_event

          private

          def copy_event
            @copied_event = Decidim::Volunteering::Event.create!(
              events_attributes.merge(address_fields).merge(event_status: Event::EVENT_STATUS_ACTIVE)
            )
          end

          def copy_event_image
            return unless @event.attached_uploader(:event_image).attached?

            @copied_event.send(:event_image).attach(@event.send(:event_image).blob)
          end

          def copy_event_attachments
            form.documents.each { |document| copy_attachment(document) }
          end

          def copy_event_gallery
            form.photos.each { |photo| copy_attachment(photo) }
          end

          def copy_extra_sponsorships
            form.extra_sponsorships.each do |sponsorship|
              Decidim::Volunteering::EventSponsorship.create!(
                event: @copied_event,
                title: sponsorship.title
              )
            end
          end

          def copy_attachment(resource)
            attachment = Decidim::Attachment.new(resource.attributes)
            attachment.id = nil
            attachment.attached_to = @attached_to
            attachment.file = resource.file.blob
            attachment.save!
          end
        end
      end
    end
  end
end
