# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      module Admin
        class CreateEvent < Decidim::Command

          include ::Decidim::GalleryMethods
          include ::Decidim::MultipleAttachmentsMethods
          include ActsAsEventCrud

          include Decidim::Volunteering::Forms::RegistrationFormCreator

          attr_reader :form, :event

          def initialize(form, questionnaire_form, current_user)
            @form = form
            @questionnaire_form = questionnaire_form
            @current_user = current_user
          end

          def call
            
            set_questionnaire_base_fields
            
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
              @attached_to = create_event!

              create_sponsorship(@event)
              create_attachments if process_attachments?
              create_gallery if process_gallery?
              
              process_registration_questionnaire
            end

            broadcast(:ok, @event)
          end

          def questionnaire_for = event

          private

          def create_event!
            @event = Decidim.traceability.create!(
              Decidim::Volunteering::Event,
              form.current_user,
              events_attributes.merge(address_fields, event_status: Event::EVENT_STATUS_ACTIVE)
            )
          end

          def create_sponsorship(event)
            form.extra_sponsorships_to_persist.each do |extra_sponsorship|
              Decidim::Volunteering::EventSponsorship.create!(
                event:,
                title: extra_sponsorship.title
              )
            end
          end
        end
      end
    end
  end
end
