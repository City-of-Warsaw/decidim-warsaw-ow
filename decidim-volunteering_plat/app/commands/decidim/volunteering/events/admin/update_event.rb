# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        class UpdateEvent < Decidim::Command

          include ::Decidim::GalleryMethods
          include ::Decidim::MultipleAttachmentsMethods
          include Decidim::Volunteering::DocumentCleanup
          include ActsAsEventCrud

          include Decidim::Volunteering::Forms::RegistrationFormCreator

          attr_reader :form, :event

          def initialize(form, questionnaire_form, event)
            @form = form
            @questionnaire_form = questionnaire_form
            @event = event
            @questionnaire = event.questionnaire
            @attached_to = event
          end

          def call

            set_questionnaire_base_fields
            set_disabled_fields if @event.event_start_date <= Time.zone.now

            if form.invalid?
              return broadcast(:invalid)
            end

            if @questionnaire_form.invalid?
              return broadcast(:invalid)
            end

            if process_attachments?
              build_attachments
              return broadcast(:invalid) if attachments_invalid?
            end

            if process_gallery?
              build_gallery
              return broadcast(:invalid) if gallery_invalid?
            end

            transaction do
              update_event!

              update_sponsorships(@event)
              photo_cleanup!
              document_cleanup!
              create_attachments if process_attachments?
              create_gallery if process_gallery?

              process_registration_questionnaire
            end

            broadcast(:ok, @event)
          end

          def questionnaire_for = event

          private

          def update_event!
            Decidim.traceability.update!(
              event,
              form.current_user,
              # The author stays the creator: an administrator editing a Partner's event must not take it over.
              events_attributes.except(:user).merge(address_fields, event_status: Event::EVENT_STATUS_ACTIVE)
            )
          end

          def update_sponsorships(event)
            extra_sponsorships = []

            form.extra_sponsorships_to_persist.each do |extra_sponsorship|
              extra_sponsorship_obj = Decidim::Volunteering::EventSponsorship.new(
                event:,
                title: extra_sponsorship.title
              )

              extra_sponsorships << extra_sponsorship_obj
            end

            event.extra_sponsorships = extra_sponsorships
            event.save!
          end

          def set_disabled_fields
            form.recipients = event.recipients
            form.registration_method = event.registration_method
            if event.registration_method_email?
              form.registration_email = event.registration_extra_data
            elsif event.registration_method_external?
              form.registration_url = event.registration_extra_data
            end
          end
        end
      end
    end
  end
end
