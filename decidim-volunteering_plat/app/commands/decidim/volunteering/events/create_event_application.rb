# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class CreateEventApplication < Decidim::Command
        include ::Decidim::MultipleAttachmentsMethods
        include WithGivenConsents

        attr_reader :form, :event

        def initialize(form, event)
          @form = form
          @event = event
          @questionnaire = event.questionnaire
        end

        def call
          return broadcast(:invalid) if form.invalid?
          return broadcast(:invalid) if answer_questionnaire == :invalid

          transaction do
            @event_application = create_event_application!
            send_in_app_notification_to_partner
            send_notification_to_partner
            send_confirmation_to_volunteer
          end

          broadcast(:ok)
        end

        private

        def answer_questionnaire
          return unless form.questionnaire

          @main_form = @form
          @errors = nil
          Decidim::Forms::Response.transaction(requires_new: true) do
            form.questionnaire.responses.each do |form_answer|
              answer = Decidim::Forms::Response.new(
                user: current_user,
                questionnaire: @questionnaire,
                question: form_answer.question,
                body: form_answer.body,
                session_token: form.context.session_token,
                ip_hash: form.context.ip_hash
              )

              build_choices(answer, form_answer)

              answer.save!

              next unless form_answer.question.has_attachments?

              # The attachments module expects `@form` to be the form with the
              # attachments
              @form = form_answer
              @attached_to = answer

              build_attachments

              if attachments_invalid?
                @errors = true
                next
              end

              create_attachments if process_attachments?
              attachment_cleanup!
            end

            @form = @main_form
            raise ActiveRecord::Rollback if @errors
          end
        end

        def build_choices(answer, form_answer)
          use_position = form_answer.sorting?

          form_answer.selected_choices.each_with_index do |choice, idx|
            choice_position = use_position ? choice.position.presence || idx : choice.position
            answer.choices.build(
              body: choice.body,
              custom_body: choice.custom_body,
              decidim_response_option_id: choice.response_option_id,
              decidim_question_matrix_row_id: choice.matrix_row_id,
              position: choice_position
            )
          end
        end

        def create_event_application!
          Decidim.traceability.create!(
            EventApplication,
            form.current_user,
            attributes,
            extra_log_attributes
          )
        end

        def attributes
          {
            first_name: form.first_name,
            last_name: form.last_name,
            email: form.email,
            organization_name: form.organization_name,
            telephone_number: form.telephone_number,
            amenities: form.amenities,
            age: current_user.additional_data.age || form.age,
            decidim_user_id: form.current_user.id,
            decidim_volunteering_event_id: event.id,
            given_consents:
          }
        end

        def consents
          return { consent_adult: form.questionnaire.tos_agreement } if current_user&.additional_data&.is_adult

          { consent_minor: form.questionnaire.tos_agreement }
        end

        def extra_log_attributes
          {
            event: {
              id: event.id,
              title: event.title
            },
            volunteer: {
              id: form.current_user&.id,
              first_name: form.current_user&.additional_data&.first_name,
              last_name: form.current_user&.additional_data&.last_name,
            }
          }
        end

        # Send in-app notification to event partner about new registration
        # This creates a notification in the partner's notification panel
        # IMPORTANT: Uses event as resource (not event_application) to avoid cascade deletion
        def send_in_app_notification_to_partner
          partner = event.user
          return unless partner

          Decidim::EventsManager.publish(
            event: "decidim.events.volunteering.events.new_event_registration",
            event_class: Decidim::Volunteering::Events::Admin::Events::NewEventRegistrationEvent,
            resource: event,  # Use parent resource for stability
            affected_users: [partner],
            extra: {
              event_id: event.id,
              event_title: event.title,  # Snapshot of data
              event_application_id: @event_application.id
            }
          )
        end

        # Send email notification to event partner if they have notifications enabled
        # Uses notification_settings to check if partner wants to receive this type of email
        def send_notification_to_partner
          partner = event.user
          return unless partner
          
          # Check if partner wants to receive notifications about new event applications
          # Uses NotificationHelper to verify notification_settings
          return unless Decidim::Volunteering::NotificationHelper.user_wants_notification?(
            partner, 
            :email_wydarzenie_zgloszenie_p, 
            default_value: true
          )

          # Send email asynchronously
          Decidim::Volunteering::Events::Admin::Events::EventApplicationMailer
            .send_new_event_application_to_partner(partner, @event_application)
            .deliver_later
        end

        # Send confirmation email to volunteer about their application submission
        # This email is mandatory and cannot be disabled by user settings
        def send_confirmation_to_volunteer
          volunteer = form.current_user
          return unless volunteer

          # Send email asynchronously - this is mandatory notification
          Decidim::Volunteering::Events::Admin::Events::EventApplicationMailer
            .send_event_application_confirmation_to_volunteer(volunteer, @event_application)
            .deliver_later
        end
      end
    end
  end
end
